// The shape of the Sib_* cells (al-runner issue 10372) under other names: a Document host with its own OnAfterGetRecord, a
// linked subform with OnAfterGetRecord, a linked list factbox with OnAfterGetCurrRecord, and a page extension that adds a
// sourceless part and hands it the row from OnAfterGetCurrRecord.
table 79945 "NSP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Message; Text[100]) { }
    }

    keys
    {
        key(PK; "No.", "Line No.") { Clustered = true; }
    }
}

page 79940 "NSP Sib Lines"
{
    PageType = ListPart;
    SourceTable = "NSP Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineMessage; Rec.Message) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 79941 "NSP Sib Box"
{
    PageType = ListPart;
    SourceTable = "NSP Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(BoxMessage; Rec.Message) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 79942 "NSP Sib Doc"
{
    PageType = Document;
    SourceTable = "NSP Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NSP Sib Lines")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NSP Sib Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 79943 "NSP Sib Doc Ext" extends "NSP Sib Doc"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Added; "NSP Message Part")
            {
                ApplicationArea = All;
                Visible = ShowPart;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        ShowPart := true;
        CurrPage.Added.Page.SetMessage(Rec.Message);
    end;

    var
        ShowPart: Boolean;
}

codeunit 79944 "NSP Sib Triggers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HostAndPartRowTriggers_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        Row: Record "NSP Row";
        Doc: TestPage "NSP Sib Doc";
    begin
        Check.SeedRows();
        SeedLines();
        Doc.OpenEdit();
        Row.Get('R2');
        Doc.GoToRecord(Row);
        Doc.Noop.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;

    local procedure SeedLines()
    var
        Line: Record "NSP Line";
    begin
        Line.DeleteAll();
        Line."No." := 'R1';
        Line."Line No." := 1;
        Line.Insert();
        Line."No." := 'R2';
        Line.Insert();
    end;
}
