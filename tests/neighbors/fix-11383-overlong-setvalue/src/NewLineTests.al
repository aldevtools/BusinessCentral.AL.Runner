page 78628 "NB OVN List"
{
    PageType = List;
    SourceTable = "NB OVH Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Plain; Rec.Plain) { ApplicationArea = All; }
                field(FFlt; Rec.FFlt) { ApplicationArea = All; }
            }
        }
    }
}

table 78628 "NB OVN Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Note; Text[10]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnModify()
    begin
        Error('HostMod');
    end;
}

page 78629 "NB OVN Host"
{
    PageType = Card;
    SourceTable = "NB OVN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Lines; "NB OVH Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }
        }
    }
}

codeunit 78628 "NB OVN Tests"
{
    // A FlowFilter entry on a new line, New() on the dialog line OpenNew() opened, and the host save that fails.
    // The comment on each test names its measured cell (corpus PR 2633), or says that it keeps main's answer.
    Subtype = Test;

    var
        H: Codeunit "NB OVH Tests";

    local procedure Rows(): Text
    var
        Row: Record "NB OVH Row";
    begin
        exit(Format(Row.Count()));
    end;

    // Z_LNext_FT_Long
    [Test]
    procedure Served_List_Next_FlowFilter_Long()
    var
        P: TestPage "NB OVN List";
    begin
        H.Seed();
        P.OpenEdit(); P.Last(); P.Next();
        P.FFlt.SetValue('abcdefghijkl');
        P.Close();
        H.Is(Rows(), '4');
    end;

    // Z_LNew_FT_Ok
    [Test]
    procedure Served_List_New_FlowFilter_Valid()
    var
        P: TestPage "NB OVN List";
    begin
        H.Seed();
        P.OpenEdit(); P.New();
        P.FFlt.SetValue('ab');
        P.Close();
        H.Is(Rows(), '4');
    end;

    // Z_LEmptyNew_FT_Ok
    [Test]
    procedure Served_List_EmptyNew_FlowFilter()
    var
        Row: Record "NB OVH Row";
        P: TestPage "NB OVN List";
    begin
        H.Seed();
        Row.DeleteAll();
        P.OpenEdit(); P.New();
        P.FFlt.SetValue('ab');
        P.Close();
        H.Is(Rows(), '0');
    end;

    // Z_LNew_FTVT_Ok: a second control stores the row.
    [Test]
    procedure Main_List_New_FlowFilter_Then_Field()
    var
        P: TestPage "NB OVN List";
    begin
        H.Seed();
        P.OpenEdit(); P.New();
        P."No.".SetValue('N1');
        P.FFlt.SetValue('ab');
        P.Plain.SetValue('v');
        P.Close();
        H.Is(Rows(), '5');
    end;

    // Z_LEmpty_FT_Ok: the line of a list opened over an empty table is stored.
    [Test]
    procedure Main_List_Empty_FlowFilter()
    var
        Row: Record "NB OVH Row";
        P: TestPage "NB OVN List";
    begin
        H.Seed();
        Row.DeleteAll();
        P.OpenEdit();
        P.FFlt.SetValue('ab');
        P.Close();
        H.Is(Rows(), '1');
    end;

    // Z_New_FT_Ok: a card stores the row.
    [Test]
    procedure Main_Card_New_FlowFilter()
    var
        P: TestPage "NB OVH Card";
    begin
        H.Seed();
        P.OpenEdit(); P.New();
        P.FFlt.SetValue('ab');
        P.Close();
        H.Is(Rows(), '5');
    end;

    // D_K_New
    [Test]
    procedure Served_ConfOpenNew_Held_New()
    var
        P: TestPage "NB OVH Conf";
    begin
        H.Seed();
        P.OpenNew();
        P."No.".SetValue('N1');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.New();
        H.Is(CopyStr(GetLastErrorText(), 1, 23), 'The length of the strin');
        H.Is(Rows(), '4');
    end;

    // Not pinned: the host's own save fails at the Close after its part held an entry.
    [Test]
    procedure Refused_HostSaveFails_HeldPart()
    var
        Head: Record "NB OVN Head";
        P: TestPage "NB OVN Host";
    begin
        H.Seed();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        P.OpenEdit();
        P.Lines.Plain.SetValue('abcdefghijkl');
        asserterror P.Note.SetValue('x');
        asserterror P.Close();
        asserterror P.Close();
    end;
}
