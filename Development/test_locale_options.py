"""Build real GearLens options, including the final EC layout transformation."""
import unittest
from pathlib import Path
from lupa.lua51 import LuaRuntime

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'Source/ElvUI_GearLens'

class GearLensLocaleOptionsTests(unittest.TestCase):
 def test_full_option_builder_retains_multilingual_manual_reader(self):
  v=LuaRuntime(unpack_returned_tuples=True)
  v.execute((ROOT/'Development/tests/wow335_mock.lua').read_text('utf-8-sig'))
  load=v.eval('function(s,n,a)return assert(loadstring(s,n))(n,a)end');ns=v.table()
  for name in (SOURCE/'ElvUI_GearLens.toc').read_text('utf-8-sig').splitlines():
   # Tooltip.lua registers the live inspect module; this test exercises options.
   if name.endswith('.lua')and name!='Tooltip.lua':load((SOURCE/name).read_text('utf-8-sig'),name,ns)
  v.globals().A=ns
  for code in ['enUS','huHU','deDE','frFR','esES','esMX','ruRU','koKR','zhCN','zhTW']:
   with self.subTest(locale=code):
    v.globals().code=code
    v.execute('''
    assert(A.DocumentationLocale:SetSelection(code));A:InsertOptions()
    help=ElvUI[1].Options.args.gearLens.args.offlineHelp
    ''')
    self.assertEqual(v.eval('help.childGroups'),'tree')
    self.assertEqual(v.eval('help.args.reading.args.language.get()'),code)
    v.execute('''
    for _,id in ipairs(A.DocumentationLocale.guide.order)do
     assert(help.args[id].args.guide.args.content.name()==A.DocumentationLocale:HelpText(id))
    end
    ''')

if __name__=='__main__':unittest.main()
