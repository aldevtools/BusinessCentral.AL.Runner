table 52180 "TIB Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; NoTarget; Integer) { Caption = 'NoTarget source'; }
        field(3; SelfClosed; Integer) { Caption = 'SelfClosed source'; }
        field(4; EmptyTg; Integer) { Caption = 'EmptyTg source'; }
        field(5; TransNo; Integer) { Caption = 'TransNo source'; }
        field(6; SecondNone; Integer) { Caption = 'SecondNone source'; }
        field(7; EndEl; Integer) { Caption = 'EndEl source'; }
        field(8; StartEl; Integer) { Caption = 'StartEl source'; }
        field(9; OnlyEl; Integer) { Caption = 'OnlyEl source'; }
        field(10; SelfMid; Integer) { Caption = 'SelfMid source'; }
        field(11; SelfEnd; Integer) { Caption = 'SelfEnd source'; }
        field(12; TwoEl; Integer) { Caption = 'TwoEl source'; }
        field(13; Nested; Integer) { Caption = 'Nested source'; }
        field(14; Comment; Integer) { Caption = 'Comment source'; }
        field(15; Cdata; Integer) { Caption = 'Cdata source'; }
        field(16; Space; Integer) { Caption = 'Space source'; }
        field(17; FirstFile; Integer) { Caption = 'FirstFile source'; }
        field(18; SecondFile; Integer) { Caption = 'SecondFile source'; }
        field(19; NoLanguageFile; Integer) { Caption = 'NoLanguageFile source'; }
        field(20; TwoTargets; Integer) { Caption = 'TwoTargets source'; }
        field(21; EmptyThenTarget; Integer) { Caption = 'EmptyThenTarget source'; }
        field(22; SelfClosedThenTarget; Integer) { Caption = 'SelfClosedThenTarget source'; }
        field(23; TargetThenEmpty; Integer) { Caption = 'TargetThenEmpty source'; }
        field(24; AltAfter; Integer) { Caption = 'AltAfter source'; }
        field(25; AltBefore; Integer) { Caption = 'AltBefore source'; }
        field(26; AltOnly; Integer) { Caption = 'AltOnly source'; }
        field(27; AltAfterEmpty; Integer) { Caption = 'AltAfterEmpty source'; }
        field(28; AltBeforeEmpty; Integer) { Caption = 'AltBeforeEmpty source'; }
        field(29; AltAfterSelfClosed; Integer) { Caption = 'AltAfterSelfClosed source'; }
        field(30; AltWithSource; Integer) { Caption = 'AltWithSource source'; }
        field(31; AfterSelfClosedFile; Integer) { Caption = 'AfterSelfClosedFile source'; }
        field(32; SourceMarkup; Integer) { Caption = 'SourceMarkup source'; }
        field(33; SourceNoUnit; Integer) { Caption = 'SourceNoUnit source'; }
        field(34; SourceComment; Integer) { Caption = 'SourceComment source'; }
        field(35; SourceAlt; Integer) { Caption = 'SourceAlt source'; }
    }
    keys
    {
        key(PK; "Entry No.") { }
    }
}

// The first `<file>` of the de-DE file has a unit of `Mb`, the second one a unit of `Ma`.
enum 52183 "TIB Choice"
{
    value(0; Ma) { Caption = 'Choice one'; }
    value(1; Mb) { Caption = 'Choice two'; }
}

// The en-US file repeats the id of one value and has no unit of the other.
enum 52182 "TIB Enum"
{
    value(0; Plain) { Caption = 'Plain source'; }
    value(1; Enu) { Caption = 'Enu source'; }
}
