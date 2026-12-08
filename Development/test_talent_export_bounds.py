"""Actual GLT1 producer/consumer agree on metadata and avoid doomed shares."""
from pathlib import Path
import os,unittest,zipfile,zlib
from lupa.lua51 import LuaRuntime,LuaError
ROOT=Path(__file__).resolve().parents[1]/'Source/ElvUI_GearLens'


def game():
    v=LuaRuntime(encoding=None,unpack_returned_tuples=True,max_memory=64*1024*1024)
    v.execute(b'''Now=0;Chats={};Wire={};Host={Talents={}};Receiver={Talents={}};Opened=0;Escapes=0
      function GetTime()return Now end
      function ChatFrame_OpenChat(text)Chats[#Chats+1]=text end
      function SendAddonMessage(prefix,message,channel,target)
        Wire[#Wire+1]={prefix=prefix,message=message,channel=channel,target=target}
        if target=='Host'then Host.Talents:ReceiveTemplate(prefix,message,channel,'Recipient')
        elseif target=='Recipient'then Receiver.Talents:ReceiveTemplate(prefix,message,channel,'Host')end
      end''')
    archive=os.environ.get('GEARLENS_TALENT_TEST_ARCHIVE')
    for leaf in ['TalentData.lua','TalentTemplates.lua','TalentShare.lua']:
        if archive:
            with zipfile.ZipFile(archive)as z:raw=z.read('ElvUI_GearLens/'+leaf)
        else:raw=(ROOT/leaf).read_bytes()
        for target in [v.globals().Host,v.globals().Receiver]:v.execute(raw,b'ElvUI_GearLens',target)
    v.execute(b'''local original=string.format
      function string.format(format,...)if format=='%%%02X'then Escapes=Escapes+1 end;return original(format,...)end
      T=Host.Talents
      function Receiver.Talents:SelectTemplate(template)Selected=template;return true end
      function Receiver.Talents:Open()Opened=Opened+1 end''')
    classify=v.eval(b"function(i)return string.char(i):match('%w')~=nil end")
    v.globals()[b'NativeWordBytes']=v.table_from({i:classify(i)for i in range(256)})
    return v


def result(value):
    return value if isinstance(value,tuple)else(value,None)


def expected(v,template,revision=b'1',source=b''):
    # Lua5.1 %w follows its C locale; keep that platform contract, serialize/CRC independently.
    safe=set(b'-._~ ')|{i for i in range(256)if v.globals().NativeWordBytes[i]}
    def esc(value):return b''.join(bytes([c])if c in safe else ('%%%02X'%c).encode()for c in value)
    rows=[]
    for i in range(1,len(template.ranks)+1):rows.append(b''.join(str(template.ranks[i][j]).encode()for j in range(1,len(template.ranks[i])+1)))
    fields=[b'GLT1',template.kind,template.key,esc(template.name),esc(template.description),revision,b'-'.join(rows),b'0,0,0,0,0,0',esc(source)]
    body=b'|'.join(fields)
    return body+b'|'+format(zlib.adler32(body)&0xffffffff,'08x').encode()


class TalentExportBoundsTests(unittest.TestCase):
    def checked(self,callback):
        try:return callback()
        except LuaError as error:
            if 'assertion failed!'in str(error)or "in function 'assert'"in str(error):self.fail(str(error))
            raise

    def test_oversized_raw_source_is_rejected_before_escape_cache_chat_or_transport(self):
        for length in [501,4096]:
            with self.subTest(length=length):
                v=game();t=v.globals().T;row=t.Empty(t,b'MAGE',b'Valid');row.description=b'Valid description';row.source=b'%'*length
                encoded,why=result(t.Encode(t,row));self.assertIsNone(encoded);self.assertEqual(b'Invalid template metadata',why)
                shared,why=result(t.Share(t,row));self.assertIsNone(shared);self.assertEqual(b'Invalid template metadata',why)
                self.assertEqual(0,v.globals().Escapes);self.assertEqual(0,len(t.shareCache));self.assertEqual(0,len(v.globals().Chats));self.assertEqual(0,len(v.globals().Wire))
                self.assertEqual(b'%'*length,row.source)

    def test_empty_and_invalid_metadata_never_export_or_cache_an_unimportable_payload(self):
        cases=[('name',b''),('description',b''),('revision',0),('revision',1.5),('revision',1000001),('revision',True),('revision',b'not-a-number'),('revision',float('inf')),('revision',float('nan'))]
        for field,value in cases:
            with self.subTest(field=field,value=value):
                v=game();t=v.globals().T;row=t.Empty(t,b'MAGE',b'Valid');row.description=b'Description';row[field.encode()]=value
                encoded,why=result(t.Encode(t,row));self.assertIsNone(encoded);self.assertEqual(b'Invalid template metadata',why)
                shared,_=result(t.Share(t,row));self.assertIsNone(shared);self.assertEqual(0,len(t.shareCache));self.assertEqual(0,len(v.globals().Chats))

    def test_valid_boundaries_coercions_and_all_class_pet_trees_keep_exact_wire(self):
        v=game();t=v.globals().T
        for key in sorted(t.trees.keys()):
            with self.subTest(tree=key):
                row=t.Empty(t,key,b'A');row.description=b'B';row.source=b''
                wire=t.Encode(t,row);self.assertEqual(expected(v,row),wire);decoded,_=result(t.Decode(t,wire));self.assertIsNotNone(decoded);self.assertEqual(key,decoded.key)
        cases=[(b'A',b'B',b'',None,b'1',b''),(b'A'*100,b'B'*1600,b'%'*500,1000000,b'1000000',b'%'*500),('Árvíz'.encode(),b'Binary\0\xff',False,False,b'1',b''),(b'Coerce',b'Description',125,b'0001',b'0001',b'125')]
        for name,description,source,revision,revision_text,source_text in cases:
            with self.subTest(name_bytes=len(name),source=type(source).__name__):
                row=t.Empty(t,b'MAGE',name);row.description=description;row.source=source;row.revision=revision
                wire=t.Encode(t,row);self.assertEqual(expected(v,row,revision_text,source_text),wire)
                decoded,_=result(t.Decode(t,wire));self.assertIsNotNone(decoded);self.assertEqual(name,decoded.name);self.assertEqual(description,decoded.description);self.assertEqual(source_text,decoded.source)

    def test_8192_and_8193_byte_boundaries_and_tostring_order_errors_are_preserved(self):
        for size in [8192,8193]:
            with self.subTest(size=size):
                v=game();t=v.globals().T;row=t.Empty(t,b'MAGE',b'A');row.description=b'B';base=expected(v,row)
                row.revision=b'0'*(size-len(base))+b'1';wire,why=result(t.Encode(t,row))
                if size==8192:
                    self.assertEqual(expected(v,row,row.revision),wire);self.assertEqual(size,len(wire));self.assertIsNotNone(result(t.Decode(t,wire))[0])
                else:self.assertIsNone(wire);self.assertEqual(b'Invalid template size (maximum 8192 bytes)',why)
        v=game()
        check=v.eval(b'''function()
          local calls={};local row=T:Empty('MAGE','Valid');row.description='Description'
          local revision=setmetatable({},{__tostring=function()calls[#calls+1]='revision';return '1'end})
          local source=setmetatable({},{__tostring=function()calls[#calls+1]='source';return 'Source'end})
          row.revision=revision;row.source=source;local data=assert(T:Encode(row));local decoded=assert(T:Decode(data))
          assert(table.concat(calls,',')=='revision,source'and decoded.source=='Source'and rawequal(row.revision,revision)and rawequal(row.source,source))
          local marker={};row.source=setmetatable({},{__tostring=function()error(marker,0)end})
          local ok,e=pcall(T.Encode,T,row);assert(not ok and e==marker)
          local reads=0;row.source=nil;setmetatable(row,{__index=function(_,k)if k=='source'then reads=reads+1;return string.rep('x',501)end end})
          local bad,why=T:Encode(row);assert(bad==nil and why=='Invalid template metadata'and reads==1)
          return true
        end''')
        self.assertIs(True,self.checked(check))

    def test_full_request_reply_path_preserves_complete_template_and_message_bounds(self):
        v=game();t=v.globals().T;row=t.Empty(t,b'MAGE',b'%'*100);row.description=b'%'*1600;row.source=b'%'*500
        shared,_=result(t.Share(t,row));self.assertIs(True,shared);self.assertEqual(1,len(v.globals().Chats))
        wire=expected(v,row,b'1',row.source);token=t.Checksum(t,wire);v.globals().Token=token
        self.checked(lambda:v.execute(b'''Receiver.Talents:RequestTemplate(Token,'Host')
          for i=1,100 do Now=i*.15;Host.Talents:ShareTick(.15);Receiver.Talents:ShareTick(.15)end
          assert(Opened==1 and next(Receiver.Talents.sharePending)==nil and #Host.Talents.shareQueue==0)
          for _,packet in ipairs(Wire)do assert(packet.prefix=='GLTAL1'and packet.channel=='WHISPER'and #packet.message<=255)end'''))
        self.assertEqual(wire,v.globals().Receiver.Talents.Encode(v.globals().Receiver.Talents,v.globals().Selected))
        self.assertEqual(39,len(v.globals().Wire))


if __name__=='__main__':unittest.main(verbosity=2)
