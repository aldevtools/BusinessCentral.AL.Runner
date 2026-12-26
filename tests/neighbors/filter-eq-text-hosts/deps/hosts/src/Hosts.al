// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testfilter/testfilter-setfilter-method
// local object: the test checks what these pages, events, triggers and extensions themselves do to TestPage.Filter.SetFilter
// Fixtures of the HXG cells (al-runner issue 8230): Worksheets over a temporary table and a FactBox part. The page extensions and the event
// subscribers are in cross-app fixture B (HxgXbExtensions.al), the tests are in the main app: tests/al-language/testpage/filters/ExtendedWorksheetCodeFilterTests.al.

enum 99182 "XA HXG Doc"
{
    Extensible = false;

    value(0; Quote) { Caption = 'Quote'; }
    value(1; "Order") { Caption = 'Order'; }
    value(2; "Return Order") { Caption = 'Return Order'; }
}

codeunit 99182 "XA HXG Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

table 99182 "XA HXG Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "XA HXG Doc") { }
        field(3; IsHist; Boolean) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// No extension, no subscriber, no part (control)
page 99182 "XA HXG Host Plain"
{
    PageType = Worksheet;
    SourceTable = "XA HXG Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    Rec.Reset();
                    Rec.DeleteAll();
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "XA HXG Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert(true);
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// A page extension whose OnOpenPage sets the variables its controls have as Visible
page 99183 "XA HXG Host VisExt"
{
    PageType = Worksheet;
    SourceTable = "XA HXG Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    Rec.Reset();
                    Rec.DeleteAll();
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "XA HXG Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert(true);
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// The page raises two events of its own, in OnOpenPage and in the action; another app subscribes
page 99184 "XA HXG Host SubEvent"
{
    PageType = Worksheet;
    SourceTable = "XA HXG Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    OnBeforeFill(Rec);
                    Rec.Reset();
                    Rec.DeleteAll();
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "XA HXG Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert(true);
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        OnBeforeOpen(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeOpen(var Line: Record "XA HXG Line")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeFill(var Line: Record "XA HXG Line")
    begin
    end;
}

// Another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page
page 99185 "XA HXG Host SubRow"
{
    PageType = Worksheet;
    SourceTable = "XA HXG Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    I: Integer;
                begin
                    Rec.Reset();
                    Rec.DeleteAll();
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "XA HXG Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert(true);
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// A FactBox part whose page extension has OnOpenPage and controls with a variable as Visible
page 99186 "XA HXG Host PartOpen"
{
    PageType = Worksheet;
    SourceTable = "XA HXG Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(InfoPart; "XA HXG Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Info: Record "XA HXG Line";
                    I: Integer;
                begin
                    Rec.Reset();
                    Rec.DeleteAll();
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "XA HXG Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert(true);
                        Info := Rec;
                        Info.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// The shapes of VisExt, SubEvent and PartOpen together
page 99187 "XA HXG Host All"
{
    PageType = Worksheet;
    SourceTable = "XA HXG Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocCtl; Rec.DocType) { ApplicationArea = All; }
                field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(InfoPart; "XA HXG Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Info: Record "XA HXG Line";
                    I: Integer;
                begin
                    OnBeforeFill(Rec);
                    Rec.Reset();
                    Rec.DeleteAll();
                    for I := 1 to 6 do begin
                        Rec.Init();
                        Rec.Id := I;
                        Rec.DocType := "XA HXG Doc".FromInteger((I - 1) mod 3);
                        Rec.IsHist := I mod 3 = 0;
                        Rec.Insert(true);
                        Info := Rec;
                        Info.Insert();
                    end;
                    Rec.FindFirst();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        OnBeforeOpen(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeOpen(var Line: Record "XA HXG Line")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeFill(var Line: Record "XA HXG Line")
    begin
    end;
}

// The FactBox part of the hosts PartOpen and All. It shows the database row with the Id of the host row.
page 99188 "XA HXG Part"
{
    PageType = CardPart;
    SourceTable = "XA HXG Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(HistCtl; Rec.IsHist) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "XA HXG Log";
    begin
        Log.Add('P:' + Format(Rec.Id));
    end;
}
