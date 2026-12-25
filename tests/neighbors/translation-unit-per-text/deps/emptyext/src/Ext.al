tableextension 52150 "TUT Empty Base Row Ext" extends "TUT Empty Base Row"
{
    fields { field(52150; Note; Text[30]) { Caption = 'Empty ext note'; } }
}

pageextension 52150 "TUT Two Cap Card Ext A" extends "TUT Two Cap Card"
{
    Caption = 'Caption of extension A';
}

pageextension 52151 "TUT Cap None Ext A" extends "TUT Cap None Card"
{
    Caption = 'Cap none ext caption';
}

page 52152 "TUT Page Unit Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";
    Caption = 'Page unit caption';
}

pageextension 52153 "TUT Close Card Ext" extends "TUT Close Card"
{
    Caption = 'Close card ext caption';
}

// The de-DE file of this app holds no unit of an enum extension.
enumextension 52154 "TUT Enu Base Ext 2" extends "TUT Enu Base Enum 2"
{
    value(52154; Six) { Caption = 'Added six'; }
}
