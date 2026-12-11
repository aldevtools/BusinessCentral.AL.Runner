// Neighbors of the blank Enum member on the new-row line of a ListPart (al-runner issue 7380) and of a CaptionClass expression
// that reads UserId (issue 8469). The objects follow corpus:"EBN Enum Blank OpenNew Tests" (EnumBlankCaptionOpenNew.al).
enum 91300 "NB Action3"
{
    Extensible = false;
    value(0; Empty) { Caption = ' ', Locked = true; }
    value(1; Replace) { Caption = 'Replace'; }
    value(2; Append) { Caption = 'Append'; }
}

enum 91301 "NB Action2"
{
    Extensible = false;
    value(0; Empty) { Caption = ' ', Locked = true; }
    value(1; Replace) { Caption = 'Replace'; }
}

// The second member is blank too: not the pinned enum.
enum 91302 "NB Action3Blank"
{
    Extensible = false;
    value(0; Empty) { Caption = ' ', Locked = true; }
    value(1; Replace) { Caption = ' ', Locked = true; }
    value(2; Append) { Caption = 'Append'; }
}

table 91300 "NB Head"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Descr; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 91301 "NB Line"
{
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[30]) { }
        field(4; Action3; Enum "NB Action3") { }
        field(5; Action2; Enum "NB Action2") { }
        field(6; Action3Blank; Enum "NB Action3Blank") { }
    }
    keys { key(PK; "Head No.", "Line No.") { Clustered = true; } }
}

page 91300 "NB Line Part"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(DescrCtl; Rec.Descr) { ApplicationArea = All; }
                field(Action3Ctl; Rec.Action3) { ApplicationArea = All; }
                field(Action2Ctl; Rec.Action2) { ApplicationArea = All; }
                field(Action3BlankCtl; Rec.Action3Blank) { ApplicationArea = All; }
            }
        }
    }
}

page 91301 "NB Head Card"
{
    PageType = Card;
    SourceTable = "NB Head";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(HeadDescrCtl; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB Line Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

page 91302 "NB Line List"
{
    PageType = List;
    SourceTable = "NB Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Action3Ctl; Rec.Action3) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 91300 "NB Enum Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(WithHead: Boolean)
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        if not WithHead then
            exit;
        Head."No." := 'H1';
        Head.Insert();
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Descr := 'one';
        Line.Action3 := Line.Action3::Replace;
        Line.Insert();
    end;

    // Pinned: OpenNew with the key typed, three members, the new-row line, the text of the blank member.
    [Test]
    procedure ThreeMembers_OpenNewWithKey_NewRow_TextOfTheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        if Host.Lines.Action3Ctl.Value() <> ' ' then
            Error('shows [%1]', Host.Lines.Action3Ctl.Value());
        Host.Close();
    end;

    // Pinned: the same after another control of the line was typed, the member itself.
    [Test]
    procedure ThreeMembers_OpenNewWithKey_AfterDescr_TheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Host.Lines.Action3Ctl.SetValue(Enum::"NB Action3"::Empty);
        Host.Close();
    end;

    // Pinned: a two-member enum, OpenNew with the key typed.
    [Test]
    procedure TwoMembers_OpenNewWithKey_NewRow_TextOfTheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Empty));
        Host.Close();
    end;

    // Pinned: three members, OpenEdit, the existing row holding another member.
    [Test]
    procedure ThreeMembers_OpenEdit_ExistingRow_TextOfTheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(true);
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays: OpenNew with no header field typed (the host is stored with its blank key, not served).
    [Test]
    procedure ThreeMembers_OpenNewBare_NewRow_TextOfTheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays: the Integer 0 on the three-member enum under OpenNew (the file types the text and the member).
    [Test]
    procedure ThreeMembers_OpenNewWithKey_NewRow_IntegerZero()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.SetValue(0);
        Host.Close();
    end;

    // Main's refusal stays: two members blank, an enum the file does not have.
    [Test]
    procedure ThreeMembersTwoBlank_OpenNewWithKey_NewRow_TextOfTheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3BlankCtl.Value(Format(Enum::"NB Action3Blank"::Empty));
        Host.Close();
    end;

    // Main's refusal stays: three members on a List page (the file types them on the ListPart only).
    [Test]
    procedure ThreeMembers_ListOpenEdit_ExistingRow_TextOfTheBlankMember()
    var
        List: TestPage "NB Line List";
        Line: Record "NB Line";
    begin
        Seed(false);
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Action3 := Line.Action3::Replace;
        Line.Insert();
        List.OpenEdit();
        List.First();
        List.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
    end;
}

table 91310 "NB Cc Setup"
{
    fields
    {
        field(1; "User ID"; Code[50]) { }
        field(2; "Column Caption"; Text[80]) { }
    }
    keys { key(PK; "User ID") { Clustered = true; } }
}

table 91311 "NB Cc Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Column1; Text[250]) { CaptionClass = '3,' + UserCaption('1'); }
        field(3; Column2; Text[250]) { CaptionClass = '3,' + UserCaption('2'); }
        field(4; Column3; Text[250]) { CaptionClass = '3,' + UserCaption('3'); }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }
    local procedure UserCaption(Which: Text): Text
    var Setup: Record "NB Cc Setup";
    begin
        if Setup.Get(UpperCase(UserId())) then
            exit(Setup."Column Caption" + Which);
        exit('none' + Which);
    end;
}

table 91312 "NB Cc Session Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Column1; Text[250]) { CaptionClass = '3,' + Format(SessionId()); }
        field(3; Column2; Text[250]) { CaptionClass = '3,' + Format(SessionId()); }
        field(4; Column3; Text[250]) { CaptionClass = '3,' + Format(SessionId()); }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

page 91310 "NB Cc List" { PageType = List; SourceTable = "NB Cc Line"; ApplicationArea = All; layout { area(Content) { repeater(R) { field(Id; Rec."Line No.") { } field(C1; Rec.Column1) { } field(C2; Rec.Column2) { } field(C3; Rec.Column3) { } } } } }
page 91311 "NB Cc Session List" { PageType = List; SourceTable = "NB Cc Session Line"; ApplicationArea = All; layout { area(Content) { repeater(R) { field(Id; Rec."Line No.") { } field(C1; Rec.Column1) { } field(C2; Rec.Column2) { } field(C3; Rec.Column3) { } } } } }

codeunit 91310 "NB Caption Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Main's refusal stays: SessionId is not the session user, nobody measured it as state free.
    [Test]
    procedure SessionIdOnly_ListOpenView()
    var
        Line: Record "NB Cc Session Line";
        P: TestPage "NB Cc Session List";
    begin
        Line."Line No." := 1;
        Line.Insert();
        P.OpenView();
    end;

    // The reporter's shape: the expression reads the setup row of UpperCase(UserId).
    [Test]
    procedure UserIdOnly_ListOpenView()
    var
        Setup: Record "NB Cc Setup";
        Line: Record "NB Cc Line";
        P: TestPage "NB Cc List";
    begin
        Setup."User ID" := UpperCase(UserId());
        Setup."Column Caption" := 'Col';
        Setup.Insert();
        Line."Line No." := 1;
        Line.Insert();
        P.OpenView();
        if P.C1.Caption() <> 'Col1' then
            Error('C1 %1', P.C1.Caption());
    end;
}
