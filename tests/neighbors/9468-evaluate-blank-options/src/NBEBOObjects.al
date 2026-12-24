// The enums and the table of the neighbor shapes of al-runner issue 9468.

enum 77401 "NB EBO Mid"
{
    Extensible = false;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(1; None) { Caption = ' '; }
    value(2; Beta) { Caption = 'Beta cap'; }
}

enum 77402 "NB EBO Two"
{
    Extensible = false;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(1; N1) { Caption = ''; }
    value(2; N2) { Caption = ' '; }
    value(3; Beta) { Caption = 'Beta cap'; }
}

enum 77403 "NB EBO Rev"
{
    Extensible = false;

    value(7; N1) { Caption = ''; }
    value(3; N2) { Caption = ' '; }
    value(1; Beta) { Caption = 'Beta cap'; }
}

enum 77404 "NB EBO Space Empty"
{
    Extensible = false;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(1; N1) { Caption = ' '; }
    value(2; N2) { Caption = ''; }
    value(3; Beta) { Caption = 'Beta cap'; }
}

enum 77405 "NB EBO Three"
{
    Extensible = false;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(1; N1) { Caption = ''; }
    value(2; N2) { Caption = ' '; }
    value(3; N3) { Caption = ''; }
    value(4; Beta) { Caption = 'Beta cap'; }
}

enum 77406 "NB EBO Last"
{
    Extensible = false;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(5; Beta) { Caption = 'Beta cap'; }
    value(10; Blank) { Caption = ''; }
}

enum 77407 "NB EBO Ext"
{
    Extensible = true;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(1; Beta) { Caption = 'Beta cap'; }
}

enumextension 77408 "NB EBO Ext Value" extends "NB EBO Ext"
{
    value(77410; ExtE) { Caption = ''; }
}

enum 77409 "NB EBO Ext Space"
{
    Extensible = true;

    value(0; Alpha) { Caption = 'Alpha cap'; }
    value(1; Beta) { Caption = 'Beta cap'; }
}

enumextension 77410 "NB EBO Ext Space Value" extends "NB EBO Ext Space"
{
    value(77411; ExtS) { Caption = ' '; }
}

enum 77411 "NB EBO First Space"
{
    Extensible = false;

    value(0; None) { Caption = ' '; }
    value(1; First) { Caption = 'First cap'; }
}

table 77400 "NB EBO Row"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Reporter; Option) { OptionMembers = First,Second,Third,,,Skip; OptionCaption = 'First one,Second one,Third one,,,Skip it'; }
        field(3; ReporterML; Option) { OptionMembers = First,Second,Third,,,Skip; OptionCaptionML = ENU = 'First one,Second one,Third one,,,Skip it'; }
        field(4; MixNoneEmpty; Option) { OptionMembers = None,"",B; OptionCaption = ',Blank1,B cap'; }
        field(5; MixEmptyNone; Option) { OptionMembers = "",None,B; OptionCaption = ',,B cap'; }
        field(6; MixEmptyNoneRev; Option) { OptionMembers = None,"",B; OptionCaption = ',,B cap'; }
        field(7; MixNoNames; Option) { OptionMembers = "",A,""; OptionCaption = ',A cap,Blank2'; }
        field(8; MixThree; Option) { OptionMembers = "",None,""; OptionCaption = ',,Blank2'; }
        field(9; MixNamed; Option) { OptionMembers = "",None,B; OptionCaption = ', ,B cap'; }
        field(10; NamedEmptyCap; Option) { OptionMembers = None,A,B; OptionCaption = ',A cap,B cap'; }
        field(11; NamedSpaceCap; Option) { OptionMembers = A,None,B; OptionCaption = 'A cap, ,B cap'; }
        field(12; NamedEmptyCapML; Option) { OptionMembers = None,A,B; OptionCaptionML = ENU = ',A cap,B cap'; }
        field(13; NamedSpaceCapML; Option) { OptionMembers = A,None,B; OptionCaptionML = ENU = 'A cap, ,B cap'; }
        field(14; Pinned; Option) { OptionMembers = " ",A,B; OptionCaption = ' ,A cap,B cap'; }
        field(15; Pair; Option) { OptionMembers = Red,Green; OptionCaption = 'Red,Green'; }
        field(16; Trio; Option) { OptionMembers = Red,Green,Blue; OptionCaption = 'Red,Green,Blue'; }
        field(17; Solo; Option) { OptionMembers = Red; OptionCaption = 'Red'; }
        field(18; Quad; Option) { OptionMembers = Red,Green,Blue,Gray; OptionCaption = 'Red,Green,Blue,Gray'; }
        field(19; Coded; Option) { OptionMembers = A1,B2; OptionCaption = 'A1,B2'; }
        field(20; EMid; Enum "NB EBO Mid") { }
        field(21; ETwo; Enum "NB EBO Two") { }
        field(22; ERev; Enum "NB EBO Rev") { }
        field(23; ESpaceEmpty; Enum "NB EBO Space Empty") { }
        field(24; EThree; Enum "NB EBO Three") { }
        field(25; ELast; Enum "NB EBO Last") { }
        field(26; EExt; Enum "NB EBO Ext") { }
        field(27; EExtSpace; Enum "NB EBO Ext Space") { }
        field(28; NamedEmptyCapMid; Option) { OptionMembers = A,None,B; OptionCaption = 'A cap,,B cap'; }
        field(29; TwoNamedEmptyCaps; Option) { OptionMembers = None,Nil,B; OptionCaption = ',,B cap'; }
        field(30; NamedSpaceCapLast; Option) { OptionMembers = A,B,None; OptionCaption = 'A cap,B cap, '; }
        field(33; NumberNames; Option) { OptionMembers = "1","2"; OptionCaption = '1,2'; }
        field(34; Twelve; Option) { OptionMembers = Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec; OptionCaption = 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec'; }
        field(35; BlankFirst; Option) { OptionMembers = " ",Invoice,Order; OptionCaption = ' ,Invoice,Order'; }
        field(36; TwoApart; Option) { OptionMembers = A,"",B,,C; OptionCaption = 'A cap,,B cap,,C cap'; }
        field(32; SpaceThenEmpty; Option) { OptionMembers = " ","",B; OptionCaption = ' ,,B cap'; }
        field(31; TwoBlanksCap; Option) { OptionMembers = A,None,B; OptionCaption = 'A cap,  ,B cap'; }
        field(40; NoneFirst; Option) { OptionMembers = None,A,B; OptionCaption = ' ,A cap,B cap'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}
