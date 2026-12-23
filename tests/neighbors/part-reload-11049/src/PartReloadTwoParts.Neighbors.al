// Neighbors of the two-part reload that the probe cells do not measure: parts without page triggers on every host type, a mixed pair,
// a part with only one of the two triggers, and a SetValue that writes no part table while a drilldown's reload is pending.
page 94840 "PRT NB Free"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
}

page 94841 "PRT NB One"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Book; Rec.Book) { }
                field("Group Code"; Rec."Group Code") { }
                field(Qty; Rec.Qty) { }
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('n ' + Rec.Book);
    end;
}

page 94842 "PRT NB Card Free"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(P1; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94843 "PRT NB LP Free"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(P1; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94844 "PRT NB WS Free"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(P1; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94845 "PRT NB Doc Free Same"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(P1; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94846 "PRT NB Card Mixed"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT NB Free")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94847 "PRT NB Card One"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
            }
            part(P1; "PRT NB One")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT NB One")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94848 "PRT NB Card Pending"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field(Plain; Rec.Plain) { }
                field(ShowBooks; ShowBooksTxt)
                {
                    Editable = false;
                    trigger OnDrillDown()
                    begin
                        Multi := true;
                        CurrPage.Update(false);
                    end;
                }
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2")
            {
                SubPageLink = "Head No." = field("No.");
                Visible = Multi;
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

codeunit 94836 "PRT NB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "SH Trace";

    local procedure Initialize()
    var
        Head: Record "PRT Head";
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        LineB.DeleteAll();
        Line.DeleteAll();
        Head.DeleteAll();
        AddHead('H1', 'OLD1');
        AddHead('H2', 'OLD2');
        AddLine('H1', 'B', 'OLD1', 1);
        AddLine('H2', 'B', 'OLD2', 2);
        AddLine('H2', 'D', 'OLD2', 3);
        Commit();
        Log.Reset();
    end;

    local procedure AddHead(No: Code[20]; GroupCode: Code[20])
    var
        Head: Record "PRT Head";
    begin
        Head."No." := No;
        Head."Group Code" := GroupCode;
        Head.Insert();
    end;

    local procedure AddLine(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    // CLAIM: after the SetValue of "Group Code" both parts show the new values (rule 1 of the probe), Free Card.
    [Test]
    procedure NB_Free_Card()
    var
        Host: TestPage "PRT NB Card Free";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/NEW2/2');
        Observer.Expect('part 2', 'B/NEW2/2');
        Observer.Verify();
    end;

    // CLAIM: after the SetValue of "Group Code" both parts show the new values (rule 1 of the probe), Free LP.
    [Test]
    procedure NB_Free_LP()
    var
        Host: TestPage "PRT NB LP Free";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/NEW2/2');
        Observer.Expect('part 2', 'B/NEW2/2');
        Observer.Verify();
    end;

    // CLAIM: after the SetValue of "Group Code" both parts show the new values (rule 1 of the probe), Free WS.
    [Test]
    procedure NB_Free_WS()
    var
        Host: TestPage "PRT NB WS Free";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/NEW2/2');
        Observer.Expect('part 2', 'B/NEW2/2');
        Observer.Verify();
    end;

    // CLAIM: after the SetValue of "Group Code" both parts show the new values (rule 1 of the probe), Free Doc SamePage.
    [Test]
    procedure NB_Free_Doc_SamePage()
    var
        Host: TestPage "PRT NB Doc Free Same";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/NEW2/2');
        Observer.Expect('part 2', 'B/NEW2/2');
        Observer.Verify();
    end;

    // CLAIM: after the SetValue of "Group Code" both parts show the new values (rule 1 of the probe), Mixed Card.
    [Test]
    procedure NB_Mixed_Card()
    var
        Host: TestPage "PRT NB Card Mixed";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/NEW2/2');
        Observer.Expect('part 2', 'B/NEW2/2');
        Observer.Verify();
    end;

    // CLAIM: after the SetValue of "Group Code" both parts show the new values (rule 1 of the probe), One Trigger Card.
    [Test]
    procedure NB_One_Trigger_Card()
    var
        Host: TestPage "PRT NB Card One";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/NEW2/2');
        Observer.Expect('part 2', 'B/NEW2/2');
        Observer.Verify();
    end;

    // CLAIM: the drilldown shows part 2 (Update(false)); a SetValue of a field whose validate writes no part table then changes no part.
    [Test]
    procedure NB_Pending_SetValueWithoutWrite()
    var
        Host: TestPage "PRT NB Card Pending";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.Drilldown();
        Host.Plain.SetValue('X');
        Observer.Observe('part 1', Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
        Observer.Observe('part 2', Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
        Host.Close();
        Observer.Expect('part 1', 'B/OLD2/2');
        Observer.Expect('part 2', 'B/OLD2/2');
        Observer.Verify();
    end;
}
