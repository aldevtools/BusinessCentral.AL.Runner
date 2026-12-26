// The de-DE and en-US files of this app hold units only for the texts whose name says "unit".
table 52100 "TUT Row"
{
    Caption = 'TUT Row caption';

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Plain; Text[30]) { Caption = 'Plain caption'; }
        field(3; "With Unit"; Text[30]) { Caption = 'With unit caption'; }
        field(4; ML; Text[30]) { CaptionML = ENU = 'ML English', DEU = 'ML Deutsch'; }
        field(5; Opt; Option) { OptionMembers = One,Two; OptionCaption = 'First,Second'; }
        field(6; "Opt Unit"; Option) { OptionMembers = One,Two; OptionCaption = 'Unit first,Unit second'; }
        field(7; Tf; TableFilter) { }
        field(8; "ML Unit"; Text[30]) { CaptionML = ENU = 'ML unit English', DEU = 'ML unit Deutsch'; }
    }
    keys { key(PK; "Entry No.") { } }
}

table 52101 "TUT Row Unit"
{
    Caption = 'Row unit caption';

    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { } }
}

enum 52100 "TUT Enum"
{
    value(0; One) { Caption = 'Enum one'; }
    value(1; Two) { Caption = 'Enum two unit'; }
}

tableextension 52100 "TUT Base Row Ext" extends "TUT Base Row"
{
    fields { field(52100; Extra; Text[30]) { Caption = 'Extra caption'; } }
}

enumextension 52100 "TUT Base Enum Ext" extends "TUT Base Enum"
{
    value(52100; Three) { Caption = 'Added three'; }
}

enumextension 52101 "TUT Base Enum Unit Ext" extends "TUT Base Enum Unit"
{
    value(52101; Four) { Caption = 'Added four unit'; }
}

page 52100 "TUT Card"
{
    PageType = Card;
    SourceTable = "TUT Row";
    Caption = 'TUT card caption';

    layout
    {
        area(Content)
        {
            field(Plain; Rec.Plain) { ApplicationArea = All; }
            field(WithUnit; Rec."With Unit") { ApplicationArea = All; }
            field(Own; Rec."Entry No.") { ApplicationArea = All; Caption = 'Own control caption'; }
            field(ClassText; Rec.Opt) { ApplicationArea = All; CaptionClass = '3,Class caption'; }
            field(ClassOnCaption; Rec.Plain) { ApplicationArea = All; CaptionClass = '3,Class on captioned field'; }
            field(MlField; Rec.ML) { ApplicationArea = All; }
        }
    }
}

page 52101 "TUT Card Unit"
{
    PageType = Card;
    SourceTable = "TUT Row";
    Caption = 'Card unit caption';

    layout { area(Content) { field(Own; Rec.Plain) { ApplicationArea = All; Caption = 'Own control unit caption'; CaptionClass = '3,Class unit caption'; } } }
}

page 52102 "TUT Card ML"
{
    PageType = Card;
    SourceTable = "TUT Row";
    CaptionML = ENU = 'Card ML English', DEU = 'Card ML Deutsch';

    layout { area(Content) { field(Plain; Rec.Plain) { ApplicationArea = All; } } }
}

page 52103 "TUT Ext Card"
{
    PageType = Card;
    SourceTable = "TUT Row";
    Caption = 'Ext card caption';

    layout { area(Content) { field(Own; Rec.Plain) { ApplicationArea = All; Caption = 'Ext own control'; } field(Other; Rec.Opt) { ApplicationArea = All; Caption = 'Ext other control'; } } }
}

pageextension 52100 "TUT Ext Card Ext" extends "TUT Ext Card"
{
    layout
    {
        modify(OWN) { Caption = 'Modified control'; }
        addlast(Content) { field(Added; Rec."Entry No.") { ApplicationArea = All; Caption = 'Added control'; } }
    }
}

pageextension 52101 "TUT Own Cap Card Ext" extends "TUT Own Cap Card"
{
    Caption = 'Caption of the page extension';

    layout
    {
        addlast(Content)
        {
            field(Seen; SeenCaption) { ApplicationArea = All; Caption = 'Seen'; }
        }
    }

    trigger OnOpenPage()
    begin
        SeenCaption := CurrPage.Caption;
    end;

    var
        SeenCaption: Text;
}

pageextension 52102 "TUT Two Cap Card Ext B" extends "TUT Two Cap Card"
{
    Caption = 'Caption of extension B';
}

page 52104 "TUT No Caption Card"
{
    PageType = Card;
    SourceTable = "TUT Row";

    layout { area(Content) { field(ClassText; Rec.Opt) { ApplicationArea = All; CaptionClass = '3,Class caption'; } } }
}

page 52105 "TUT Host"
{
    PageType = Card;

    layout { area(Content) { part(OwnCap; "TUT Own Cap Card") { ApplicationArea = All; } part(Class; "TUT Card") { ApplicationArea = All; } } }
}

pageextension 52103 "TUT Cap None Ext B" extends "TUT Cap None Card"
{
    layout { addlast(Content) { field(Extra; Rec."Entry No.") { ApplicationArea = All; } } }
}

tableextension 52101 "TUT Empty Base Row Ext 2" extends "TUT Empty Base Row"
{
    fields { field(52101; Note2; Text[30]) { Caption = 'Second ext note'; } }
}

page 52106 "TUT Uncap Card"
{
    PageType = Card;
    SourceTable = "TUT Row";
}

pageextension 52104 "TUT Uncap Ext" extends "TUT Uncap Card"
{
    Caption = 'Own app ext caption';
}

pageextension 52105 "TUT Unit Cap Ext" extends "TUT Unit Cap Card"
{
    Caption = 'Unit ext caption';
}

pageextension 52106 "TUT Page Unit Ext" extends "TUT Page Unit Card"
{
    Caption = 'Ext over page unit';
}

// Texts with a unit in the en-US file and none in the de-DE file.
table 52110 "TUT Enu Only"
{
    Caption = 'Enu tab';
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Fld; Integer) { Caption = 'Enu fld'; }
    }
    keys { key(PK; "No.") { } }
}

page 52110 "TUT Enu Card"
{
    PageType = Card;
    SourceTable = "TUT Enu Only";
    Caption = 'Enu page';
    layout
    {
        area(Content)
        {
            field(OwnCaption; Rec."No.") { ApplicationArea = All; Caption = 'Enu ctl'; }
            field(SourceCaption; Rec.Fld) { ApplicationArea = All; }
            field(ClassText; Rec."No.") { ApplicationArea = All; CaptionClass = '3,Enu class'; }
        }
    }
}

// A field with a de-DE unit in a table whose caption has none.
table 52111 "TUT Field Unit"
{
    Caption = 'Field unit tab';
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Fld; Integer) { Caption = 'Field unit fld'; }
    }
    keys { key(PK; "No.") { } }
}

// A page whose de-DE unit repeats the source caption: the text is the one without a translation file.
page 52127 "TUT Same Card"
{
    PageType = Card;
    SourceTable = "TUT Row";
    Caption = 'Same caption';

    layout { area(Content) { field(Seen; SeenCaption) { ApplicationArea = All; Caption = 'Seen'; } } }

    trigger OnOpenPage()
    begin
        SeenCaption := CurrPage.Caption;
    end;

    var
        SeenCaption: Text;
}

// A page whose extension repeats its caption.
page 52128 "TUT Same Ext Card"
{
    PageType = Card;
    SourceTable = "TUT Row";
    Caption = 'Same ext caption';
}

pageextension 52129 "TUT Same Ext" extends "TUT Same Ext Card"
{
    Caption = 'Same ext caption';
}
