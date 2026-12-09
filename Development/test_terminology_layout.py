"""Reviewed HU terminology and bounded, addon-owned button captions (Lua 5.1)."""
import unittest
from test_localization import runtime

CASES = [(' enchant   |   ', ' enchant   |   '), ('This template belongs to a different class or pet tree.', 'A sablon másik classhoz vagy petfához tartozik.'), ('All four qualities are enabled by default. Keep uncommon and rare items while levelling. Narrow the filter for raid gear. Scores require native item data to be available.', 'Alapból mind a négy minőség engedélyezett. Fejlődés közben az uncommon és rare itemeket is értékeld; raidfelszereléshez szűkíts. A pontozáshoz natív itemadat szükséges.'), ('Armor Penetration', 'Armor Penetration'), ('Automatikus (talent / szerep)', 'Automatikus (talent / szerep)'), ('Cannot compare a different class or pet tree.', 'Másik class vagy petfa nem hasonlítható össze.'), ('Choose which item qualities GearLens evaluates. The filter applies to normal, Alt and Shift candidate tooltips. Equipped comparison gear may have a different quality.', 'Mely itemek kapjanak GearLens-értékelést? A szűrő a normál tooltipre, az Alt-részletekre és a Shift-összehasonlítás jelöltjére is érvényes. A viselt összehasonlítási alap más minőségű is lehet.'), ('Enchant', 'Enchant'), ('Item data missing', 'Itemadat hiányzik'), ('Item data unavailable', 'Itemadat nem olvasható'), ('Item quality', 'Item quality'), ('Item tooltip still missing', 'Itemtooltip még hiányzik'), ('Item/gem/enchant or socket bonus data missing; advice is not ready.', 'Item/gem/enchant vagy socketbónusz adata hiányzik; ajánlás még nincs.'), ("Character and item tooltips, your character sheet and Inspect. Uses actual equipment on a scale aligned with the spec reference's traditional GS. The switch controls display only; shared GS/GLS storage remains available.", 'Karakter- és itemtooltip, saját karakterlap és inspect. Tényleges felszerelés, a specreferencia hagyományos GS-éhez igazított skálán. A kapcsoló csak a megjelenítést vezérli; a GS/GLS közös tárolását nem tiltja.'), ('Partial item effect:', 'Itemhatás részleges:'), ('Partial item effect; proc/set calculation is not validated.', 'Itemhatás részleges; nincs igazolt proc/szettszámítás.'), ('Planned glyph; this does not learn it or create the item.', 'Tervezett glyph; ez nem tanulja meg és nem készíti el az itemet.'), ('no active spec', 'nincs aktív spec'), ('tooltip-empty', 'Itemtooltip még hiányzik')]
ALIASES = [('A sablon másik kaszthoz vagy petfához tartozik.', 'A sablon másik classhoz vagy petfához tartozik.', 'THIS_TEMPLATE_BELONGS_TO_A_DIFFERENT_CLASS_OR_PET_TR_F33EE99C'), ('Alapból mind a négy minőség engedélyezett. Fejlődés közben hagyd bekapcsolva a zöldet és a kéket is; csak raid tárgyakhoz szűkíthetsz lilára és narancsra. A pontozáshoz a kliensből betöltött tárgyadat szükséges.', 'Alapból mind a négy minőség engedélyezett. Fejlődés közben az uncommon és rare itemeket is értékeld; raidfelszereléshez szűkíts. A pontozáshoz natív itemadat szükséges.', 'ALL_FOUR_QUALITIES_ARE_ENABLED_BY_DEFAULT_KEEP_UNCOM_19BD8F85'), ('Másik kaszt vagy petfa nem hasonlítható össze.', 'Másik class vagy petfa nem hasonlítható össze.', 'CANNOT_COMPARE_A_DIFFERENT_CLASS_OR_PET_TREE_6FC4076E'), ('Mely tárgyak kapjanak GearLens-értékelést? A szűrő a normál tooltipre, az Alt-részletekre és a Shift-összehasonlítás jelöltjére is érvényes. A viselt összehasonlítási alap más minőségű is lehet.', 'Mely itemek kapjanak GearLens-értékelést? A szűrő a normál tooltipre, az Alt-részletekre és a Shift-összehasonlítás jelöltjére is érvényes. A viselt összehasonlítási alap más minőségű is lehet.', 'CHOOSE_WHICH_ITEM_QUALITIES_GEARLENS_EVALUATES_THE_F_C1E1C96D'), ('Tárgyadat hiányzik', 'Itemadat hiányzik', 'ITEM_DATA_MISSING_D91C6868'), ('Tárgyadat nem olvasható', 'Itemadat nem olvasható', 'ITEM_DATA_UNAVAILABLE_80F91C98'), ('Tárgyleírás még hiányzik', 'Itemtooltip még hiányzik', 'TOOLTIP_EMPTY_C97D30C6'), ('Tárgy/gem/enchant vagy socketbónusz adata hiányzik; ajánlás még nincs.', 'Item/gem/enchant vagy socketbónusz adata hiányzik; ajánlás még nincs.', 'ITEM_GEM_ENCHANT_OR_SOCKET_BONUS_DATA_MISSING_ADVICE_C0688792'), ('Karakter- és tárgy-tooltip, saját karakterlap és inspect. Tényleges felszerelés, a specreferencia hagyományos GS-éhez igazított skálán. A kapcsoló csak a megjelenítést vezérli; a GS/GLS közös tárolását nem tiltja.', 'Karakter- és itemtooltip, saját karakterlap és inspect. Tényleges felszerelés, a specreferencia hagyományos GS-éhez igazított skálán. A kapcsoló csak a megjelenítést vezérli; a GS/GLS közös tárolását nem tiltja.', 'KARAKTER_S_T_RGY_TOOLTIP_SAJ_T_KARAKTERLAP_S_INSPECT_254B6906'), ('Tárgyhatás részleges:', 'Itemhatás részleges:', 'PARTIAL_ITEM_EFFECT_0CEF8ABF'), ('Tárgyhatás részleges; nincs igazolt proc/szettszámítás.', 'Itemhatás részleges; nincs igazolt proc/szettszámítás.', 'PARTIAL_ITEM_EFFECT_PROC_SET_CALCULATION_IS_NOT_VALI_0F682068'), ('Tervezett glyph; ez nem tanulja meg és nem készíti el a tárgyat.', 'Tervezett glyph; ez nem tanulja meg és nem készíti el az itemet.', 'PLANNED_GLYPH_THIS_DOES_NOT_LEARN_IT_OR_CREATE_THE_I_56AFC907'), ('nincs aktív talent', 'nincs aktív spec', 'NO_ACTIVE_SPEC_BCCC0820'), ('Tárgyleírás még hiányzik', 'Itemtooltip még hiányzik', 'TOOLTIP_EMPTY_C97D30C6')]
HAS_BUTTON_LAYOUT = True

def client():
    v=runtime('huHU')
    if v.globals().L is None:v.globals().L=v.globals().A.Locale
    return v

class TerminologyLayoutTests(unittest.TestCase):
    def test_corrected_source_labels_keep_multilingual_aliases(self):
        v=client();g=v.globals()
        for i,(before,after,key) in enumerate(ALIASES):
            with self.subTest(case=i):
                g.before=before;g.after=after;g.key=key
                for code in ('huHU','enUS','deDE','frFR','ruRU','zhCN'):
                    g.code=code
                    self.assertEqual(v.eval('L:Source(after,code)'),v.eval('L:TextID(key,code)'))
                    self.assertEqual(v.eval('L:Source(before,code)'),v.eval('L:Source(after,code)'))

    def test_game_terms_ignore_obsolete_inline_hungarian(self):
        v=client()
        for i,term in enumerate(('Guild','Main','Alt','Class','Spec','Spell','Talent','Glyph','Quest','Loot','Cooldown','Premade','Healer','Tank','Strength','Armor Penetration')):
            with self.subTest(case=i):
                v.globals().term=term
                self.assertEqual(v.eval('L:Text(term,"Elavult magyarítás")'),term)

    def test_reviewed_hungarian_reaches_legacy_and_catalog_paths(self):
        v=client();g=v.globals()
        for i,(english,expected) in enumerate(CASES):
            with self.subTest(case=i):
                g.english=english;g.expected=expected
                self.assertEqual(v.eval('L:Text(english,"obsolete translation")'),expected)
                self.assertEqual(v.eval('L:TextID(L.englishIndex[english])'),expected)
                self.assertEqual(v.eval('L:Source(english)'),expected)

    def test_unreviewed_manual_text_and_non_hungarian_locale_keep_their_contract(self):
        v=client();g=v.globals()
        self.assertEqual(v.eval('L:Text("Uncatalogued local caption","Egyedi felirat")'),'Egyedi felirat')
        for i,(english,_) in enumerate(CASES):
            with self.subTest(case=i):
                g.english=english
                for code in ('enUS','deDE','frFR','ruRU','zhCN'):
                    g.code=code
                    self.assertEqual(v.eval('L:Text(english,"obsolete translation",code)'),v.eval('L:TextID(L.englishIndex[english],code)'))
        self.assertEqual(v.eval('GetLocale()'),'huHU')

    def layout(self):
        v=client()
        self.assertIsNotNone(v.globals().L.FitButton,'Caption layout API must exist')
        v.execute('''
        function widget(width)
         local b={width=width,scripts={}}
         local f={points={},text="Very long Hungarian caption",font="profile font",size=15,wrap=true}
         function f:ClearAllPoints()self.points={}end
         function f:SetPoint(point,parent,relative,x,y)self.points[point]={parent=parent,x=x,y=y}end
         function f:SetWordWrap(value)self.wrap=value end
         function f:SetNonSpaceWrap(value)self.nonspace=value end
         function f:SetJustifyV(value)self.vertical=value end
         function f:GetText()return self.text end
         function f:GetStringWidth()return #self.text*8 end
         function f:GetWidth()
          local left=self.points.LEFT;local right=self.points.RIGHT
          if left and right then return right.parent.width+right.x-left.x end
          return #self.text*8
         end
         function b:GetFontString()return f end
         function b:GetScript(event)return self.scripts[event]end
         function b:SetScript(event,handler)self.scripts[event]=handler end
         function b:IsProtected()return self.protected end
         b.label=f;return b
        end
        GameTooltip={visible=false}
        function GameTooltip:SetOwner(owner)self.owner=owner end
        function GameTooltip:GetOwner()return self.owner end
        function GameTooltip:SetText(text)self.text=text end
        function GameTooltip:Show()self.visible=true end
        function GameTooltip:Hide()self.visible=false end
        ''')
        return v

    def test_caption_bounds_follow_resize_without_changing_text_or_profile_font(self):
        v=self.layout();v.execute('b=widget(100);L:FitButton(b)')
        self.assertEqual(v.eval('b.label:GetWidth()'),92)
        v.execute('b.width=52')
        self.assertEqual(v.eval('b.label:GetWidth()'),44)
        self.assertEqual(v.eval('b.label.text'),'Very long Hungarian caption')
        self.assertEqual(v.eval('b.label.font'),'profile font')
        self.assertEqual(v.eval('b.label.size'),15)
        self.assertFalse(v.eval('b.label.wrap'));self.assertFalse(v.eval('b.label.nonspace'))
        v.execute('b.width=400')
        self.assertEqual(v.eval('b.label:GetWidth()'),392)

    def test_clipped_caption_tooltip_preserves_existing_handlers_and_owner(self):
        v=self.layout();v.execute('b=widget(80);L:FitButton(b);b.scripts.OnEnter(b)')
        self.assertTrue(v.eval('GameTooltip.visible'))
        self.assertEqual(v.eval('GameTooltip.text'),'Very long Hungarian caption')
        v.execute('other={};GameTooltip.owner=other;b.scripts.OnLeave(b)')
        self.assertTrue(v.eval('GameTooltip.visible'))
        v.execute('GameTooltip.owner=b;b.scripts.OnLeave(b)')
        self.assertFalse(v.eval('GameTooltip.visible'))
        v.execute('b.width=400;b.scripts.OnEnter(b)')
        self.assertFalse(v.eval('GameTooltip.visible'))
        v.execute('''
        b.scripts.OnEnter=nil;b.scripts.OnLeave=nil
        L:FitButton(b);enter=b.scripts.OnEnter;leave=b.scripts.OnLeave
        L:FitButton(b)
        assert(b.scripts.OnEnter==enter and b.scripts.OnLeave==leave)
        c=widget(80);handler=function()end;c.scripts.OnEnter=handler
        L:FitButton(c);assert(c.scripts.OnEnter==handler and c.scripts.OnLeave==nil)
        ''')

    def test_protected_and_label_free_buttons_are_untouched(self):
        v=self.layout();v.execute('''
        b=widget(80);b.protected=true;L:FitButton(b)
        assert(next(b.label.points)==nil and next(b.scripts)==nil and b.label.wrap)
        c={GetFontString=function()end};L:FitButton(c);L:FitButton(nil)
        ''')

if __name__=='__main__':unittest.main()
