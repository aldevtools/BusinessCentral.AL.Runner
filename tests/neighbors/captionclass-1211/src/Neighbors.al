// Neighbors of the blank Enum member on the new-row line of a ListPart (al-runner issue 7380).
// The objects follow corpus:"EBN Enum Blank OpenNew Tests" (EnumBlankCaptionOpenNew.al).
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
        field(7; Descr2; Text[30]) { }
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
                field(Descr2Ctl; Rec.Descr2) { ApplicationArea = All; }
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

// A host key with InitValue (a field property the pin does not have).
table 91302 "NB HeadInit"
{
    fields
    {
        field(1; "No."; Code[20]) { InitValue = 'X'; }
        field(2; Descr; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 91303 "NB HeadInit Card"
{
    PageType = Card;
    SourceTable = "NB HeadInit";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB Line Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
}

// The part is linked to a header field that is not the key.
page 91304 "NB Head DescrLink Card"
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
                SubPageLink = "Head No." = field(Descr);
            }
        }
    }
}

// A key of two fields.
table 91303 "NB HeadTwo"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Sub; Code[20]) { }
    }
    keys { key(PK; "No.", Sub) { Clustered = true; } }
}

page 91305 "NB HeadTwo Card"
{
    PageType = Card;
    SourceTable = "NB HeadTwo";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(SubCtl; Rec.Sub) { ApplicationArea = All; }
            part(Lines; "NB Line Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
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

    local procedure SeedLines(Count: Integer; First: Enum "NB Action3")
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        i: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        for i := 1 to Count do begin
            Line."Head No." := 'H1';
            Line."Line No." := i * 10000;
            Line.Descr := 'one';
            if i = 1 then
                Line.Action3 := First
            else
                Line.Action3 := Line.Action3::Replace;
            Line.Insert();
        end;
    end;

    // Main's refusal stays (HIGH 1): a header key with InitValue, OpenNew, nothing typed.
    [Test]
    procedure ThreeMembers_OpenNew_KeyWithInitValue_NothingTyped()
    var
        Host: TestPage "NB HeadInit Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 1): a header key of two fields, one typed.
    [Test]
    procedure ThreeMembers_OpenNew_TwoFieldKey_OneTyped()
    var
        Host: TestPage "NB HeadTwo Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 1): the key typed and another header field typed too.
    [Test]
    procedure ThreeMembers_OpenNew_KeyAndHeadDescrTyped()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.HeadDescrCtl.SetValue('d');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 1): the key typed after the part was moved.
    [Test]
    procedure ThreeMembers_OpenNew_KeyTypedAfterPartMoved()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.Lines.Last();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 2): the part is linked to a header field that is not the key.
    [Test]
    procedure ThreeMembers_OpenNew_LinkReadsNonKeyField()
    var
        Host: TestPage "NB Head DescrLink Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 3): New() on the host after OpenEdit.
    [Test]
    procedure ThreeMembers_OpenEdit_HostNew_NewRow()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(true);
        Host.OpenEdit();
        Host.New();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Served under the assumption: OpenEdit with no line, with two lines (main refused both).
    [Test]
    procedure ThreeMembers_OpenEdit_NoLines_NewRow()
    var
        Host: TestPage "NB Head Card";
    begin
        SeedLines(0, Enum::"NB Action3"::Replace);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    [Test]
    procedure ThreeMembers_OpenEdit_TwoLines_NewRow()
    var
        Host: TestPage "NB Head Card";
    begin
        SeedLines(2, Enum::"NB Action3"::Replace);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 4): the existing row holds the last member, the blank member.
    [Test]
    procedure ThreeMembers_OpenEdit_ExistingRow_HoldsAppend()
    var
        Host: TestPage "NB Head Card";
    begin
        SeedLines(1, Enum::"NB Action3"::Append);
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    [Test]
    procedure ThreeMembers_OpenEdit_ExistingRow_HoldsBlank()
    var
        Host: TestPage "NB Head Card";
    begin
        SeedLines(1, Enum::"NB Action3"::Empty);
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 4): stored lines under the typed key of an OpenNew host.
    [Test]
    procedure ThreeMembers_OpenNewWithKey_StoredLineUnderTheKey()
    var
        Host: TestPage "NB Head Card";
        Line: Record "NB Line";
    begin
        Seed(false);
        Line."Head No." := 'H1';
        Line."Line No." := 10000;
        Line.Action3 := Line.Action3::Replace;
        Line.Insert();
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 5): New() on the part with three members, OpenNew with the key.
    [Test]
    procedure ThreeMembers_OpenNewWithKey_PartNew()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.New();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 5): New() on the part with three members, OpenEdit.
    [Test]
    procedure ThreeMembers_OpenEdit_PartNew()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(true);
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 5): the same control typed twice, the last member first.
    [Test]
    procedure ThreeMembers_OpenNewWithKey_SameControlTwice()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Append));
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (HIGH 5): another enum control of the line typed first.
    [Test]
    procedure ThreeMembers_OpenNewWithKey_OtherEnumTypedFirst()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(false);
        Host.OpenNew();
        Host.NoCtl.SetValue('H1');
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.Action2Ctl.Value(Format(Enum::"NB Action2"::Replace));
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;

    // Main's refusal stays (LOW 2): OpenEdit, the new-row line made dirty by Descr first (an excluded cell).
    [Test]
    procedure ThreeMembers_OpenEdit_AfterDescr_TheBlankMember()
    var
        Host: TestPage "NB Head Card";
    begin
        Seed(true);
        Host.OpenEdit();
        Host.Lines.Last();
        Host.Lines.Next();
        Host.Lines.DescrCtl.SetValue('typed');
        Host.Lines.Action3Ctl.Value(Format(Enum::"NB Action3"::Empty));
        Host.Close();
    end;
}
