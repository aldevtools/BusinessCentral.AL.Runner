// The shape of the NST_ExtDoc cells (al-runner issue 10372) under other names: a page extension adds a sourceless part,
// hidden when the host opens, and the host's OnAfterGetCurrRecord shows it and hands it the row's text.
page 79910 "NSP Shown Card"
{
    PageType = Document;
    SourceTable = "NSP Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(QuietPart; "NSP Quiet Part") { ApplicationArea = All; }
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
}

pageextension 79911 "NSP Shown Card Ext" extends "NSP Shown Card"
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

codeunit 79917 "NSP Shown Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ExtensionPart_HostRowTrigger_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        Row: Record "NSP Row";
        Card: TestPage "NSP Shown Card";
    begin
        Check.SeedRows();
        Card.OpenEdit();
        Row.Get('R2');
        Card.GoToRecord(Row);
        Card.Noop.Invoke();
        Check.Expect(Card.Added.MessageText.Value(), 'Hello from R2');
        Card.Close();
    end;
}
