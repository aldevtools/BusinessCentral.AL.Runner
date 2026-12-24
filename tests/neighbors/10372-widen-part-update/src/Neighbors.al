// The shape of the Sib_* cells (al-runner issue 10372) under other names: a Document host with its own OnAfterGetRecord, a
// linked subform with OnAfterGetRecord, a linked list factbox with OnAfterGetCurrRecord, and a page extension that adds a
// sourceless part and hands it the row from OnAfterGetCurrRecord.
page 79940 "NSP Sib Lines"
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

    actions
    {
        addlast(Processing)
        {
            action(AskThenHostUpdate)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Added.Page.SetMessage(Rec.Message);
                    CurrPage.Update(false);
                end;
            }
            action(HostUpdateThenAsk)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                    CurrPage.Added.Page.SetMessage(Rec.Message);
                end;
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
        Doc.OpenEdit();
        Row.Get('R2');
        Doc.GoToRecord(Row);
        Doc.Noop.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R2');
        Doc.Close();
    end;
}
codeunit 79915 "NSP Check"
{
    procedure SeedRows()
    var
        Row: Record "NSP Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Message := 'Hello from R1';
        Row.Insert();
        Row."No." := 'R2';
        Row.Message := 'Hello from R2';
        Row.Insert();
    end;

    procedure Expect(Actual: Variant; Expected: Variant)
    begin
        if Format(Actual) <> Format(Expected) then
            Error('Expected %1, found %2.', Expected, Actual);
    end;

    // No cell has a host Update beside the part's ask: refused in both orders.
    [Test]
    procedure HostUpdateAfterThePartsAsk()
    var
        Check: Codeunit "NSP Check";
        Doc: TestPage "NSP Sib Doc";
    begin
        Check.SeedRows();
        Doc.OpenEdit();
        Doc.AskThenHostUpdate.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R1');
        Doc.Close();
    end;

    [Test]
    procedure HostUpdateBeforeThePartsAsk()
    var
        Check: Codeunit "NSP Check";
        Doc: TestPage "NSP Sib Doc";
    begin
        Check.SeedRows();
        Doc.OpenEdit();
        Doc.HostUpdateThenAsk.Invoke();
        Check.Expect(Doc.Added.MessageText.Value(), 'Hello from R1');
        Doc.Close();
    end;
}
