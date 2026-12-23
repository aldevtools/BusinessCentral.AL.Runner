table 94800 "PRT Head"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Group Code"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "PRT Line";
            begin
                Line.SetRange("Head No.", "No.");
                Line.ModifyAll("Group Code", "Group Code");
            end;
        }
        field(3; "Code B"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "PRT Line B";
            begin
                Line.SetRange("Head No.", "No.");
                Line.ModifyAll("Group Code", "Code B");
            end;
        }
        field(5; Plain; Code[20]) { }
        field(4; "Code AB"; Code[20])
        {
            trigger OnValidate()
            var
                Line: Record "PRT Line";
                LineB: Record "PRT Line B";
            begin
                Line.SetRange("Head No.", "No.");
                Line.ModifyAll("Group Code", "Code AB");
                LineB.SetRange("Head No.", "No.");
                LineB.ModifyAll("Group Code", "Code AB");
            end;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 94801 "PRT Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
        field(4; Qty; Integer) { }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

table 94802 "PRT Line B"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; Book; Code[10]) { }
        field(3; "Group Code"; Code[20]) { }
        field(4; Qty; Integer) { }
    }
    keys { key(PK; "Head No.", Book) { Clustered = true; } }
}

page 94803 "PRT Lines 1"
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
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o1');
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r1 ' + Rec.Book);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c1 ' + Rec.Book);
    end;
}

page 94804 "PRT Lines 2"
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
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o2');
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r2 ' + Rec.Book);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c2 ' + Rec.Book);
    end;
}

page 94805 "PRT Lines 2B"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Line B";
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
    trigger OnOpenPage()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('o2');
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('r2 ' + Rec.Book);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "SH Trace";
    begin
        Log.Add('c2 ' + Rec.Book);
    end;
}

page 94806 "PRT Card S V"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94807 "PRT Card S H"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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

page 94808 "PRT Card T V"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            part(P2; "PRT Lines 2B")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94809 "PRT Card T H"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            part(P2; "PRT Lines 2B")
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

page 94810 "PRT Doc S V"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94811 "PRT Doc S H"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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

page 94812 "PRT Doc T V"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            part(P2; "PRT Lines 2B")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94813 "PRT Doc T H"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            part(P2; "PRT Lines 2B")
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

page 94814 "PRT LP S V"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94815 "PRT LP T V"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2B")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94816 "PRT WS S V"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94817 "PRT WS T V"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PRT Head";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field("Group Code"; Rec."Group Code") { }
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2B")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94818 "PRT Card Plain"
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
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94819 "PRT Doc Plain"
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
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 2")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94820 "PRT Doc Same"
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
            }
            part(P1; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(P2; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
        }
    }
    var
        Multi: Boolean;
        ShowBooksTxt: Label 'More books';
}

page 94821 "PRT Reporter Card"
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
                field("Code B"; Rec."Code B") { }
                field("Code AB"; Rec."Code AB") { }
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
            part(Always; "PRT Lines 1")
            {
                SubPageLink = "Head No." = field("No.");
            }
            part(Shown; "PRT Lines 1")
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

codeunit 94830 "PRT Card Tests"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTCardSV(var Host: TestPage "PRT Card S V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTCardSV(var Host: TestPage "PRT Card S V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTCardSV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTCardSV(Name: Text; var Host: TestPage "PRT Card S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTCardSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTCardSV(Host));
    end;

    local procedure Txt2_PRTCardSV(var Host: TestPage "PRT Card S V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTCardSV(var Host: TestPage "PRT Card S V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTCardSV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTCardSV(Name: Text; var Host: TestPage "PRT Card S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTCardSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTCardSV(Host));
    end;

    local procedure Read2h_PRTCardSV(var Host: TestPage "PRT Card S V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTCardSH(var Host: TestPage "PRT Card S H"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTCardSH(var Host: TestPage "PRT Card S H") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTCardSH(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTCardSH(Name: Text; var Host: TestPage "PRT Card S H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTCardSH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTCardSH(Host));
    end;

    local procedure Txt2_PRTCardSH(var Host: TestPage "PRT Card S H"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTCardSH(var Host: TestPage "PRT Card S H") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTCardSH(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTCardSH(Name: Text; var Host: TestPage "PRT Card S H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTCardSH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTCardSH(Host));
    end;

    local procedure Read2h_PRTCardSH(var Host: TestPage "PRT Card S H"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTCardTV(var Host: TestPage "PRT Card T V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTCardTV(var Host: TestPage "PRT Card T V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTCardTV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTCardTV(Name: Text; var Host: TestPage "PRT Card T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTCardTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTCardTV(Host));
    end;

    local procedure Txt2_PRTCardTV(var Host: TestPage "PRT Card T V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTCardTV(var Host: TestPage "PRT Card T V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTCardTV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTCardTV(Name: Text; var Host: TestPage "PRT Card T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTCardTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTCardTV(Host));
    end;

    local procedure Read2h_PRTCardTV(var Host: TestPage "PRT Card T V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTCardTH(var Host: TestPage "PRT Card T H"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTCardTH(var Host: TestPage "PRT Card T H") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTCardTH(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTCardTH(Name: Text; var Host: TestPage "PRT Card T H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTCardTH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTCardTH(Host));
    end;

    local procedure Txt2_PRTCardTH(var Host: TestPage "PRT Card T H"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTCardTH(var Host: TestPage "PRT Card T H") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTCardTH(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTCardTH(Name: Text; var Host: TestPage "PRT Card T H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTCardTH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTCardTH(Host));
    end;

    local procedure Read2h_PRTCardTH(var Host: TestPage "PRT Card T H"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure Card_S_V_Rnone_WA()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSV('after 1', Host, false);
        Read2_PRTCardSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_V_Rfirst_WA()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSV('after 1', Host, false);
        Read2_PRTCardSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_V_Rsecond_WA()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSV('after 1', Host, false);
        Read2_PRTCardSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_V_Rboth_WA()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSV(Host));
        Observer.Observe('before 2', Txt2_PRTCardSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSV('after 1', Host, false);
        Read2_PRTCardSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_V_Rnone_WA_P2First()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read2_PRTCardSV('after 2', Host, false);
        Read1_PRTCardSV('after 1', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_V_Rboth_WA_P2First()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSV(Host));
        Observer.Observe('before 2', Txt2_PRTCardSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read2_PRTCardSV('after 2', Host, false);
        Read1_PRTCardSV('after 1', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_H_Rnone_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_H_Rfirst_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_H_Rsecond_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_H_Rboth_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSH(Host));
        Observer.Observe('before 2', Txt2_PRTCardSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_S_Rnone_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_S_Rfirst_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_S_Rsecond_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_S_Rboth_WA()
    var
        Host: TestPage "PRT Card S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardSH(Host));
        Observer.Observe('before 2', Txt2_PRTCardSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardSH('after 1', Host, false);
        Read2_PRTCardSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rnone_WA()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rnone_WB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rnone_WAB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rfirst_WA()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rfirst_WB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rfirst_WAB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rsecond_WA()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rsecond_WB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rsecond_WAB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rboth_WA()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTV(Host));
        Observer.Observe('before 2', Txt2_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rboth_WB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTV(Host));
        Observer.Observe('before 2', Txt2_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_V_Rboth_WAB()
    var
        Host: TestPage "PRT Card T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTV(Host));
        Observer.Observe('before 2', Txt2_PRTCardTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTV('after 1', Host, false);
        Read2_PRTCardTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rnone_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rnone_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rnone_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rfirst_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rfirst_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rfirst_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rsecond_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rsecond_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rsecond_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rboth_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rboth_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_H_Rboth_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rnone_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rnone_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rnone_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rfirst_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rfirst_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rfirst_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rsecond_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rsecond_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rsecond_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rboth_WA()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rboth_WB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_T_S_Rboth_WAB()
    var
        Host: TestPage "PRT Card T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardTH(Host));
        Observer.Observe('before 2', Txt2_PRTCardTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardTH('after 1', Host, false);
        Read2_PRTCardTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;
}

codeunit 94831 "PRT Document Tests"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTDocSV(var Host: TestPage "PRT Doc S V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocSV(var Host: TestPage "PRT Doc S V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocSV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocSV(Name: Text; var Host: TestPage "PRT Doc S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocSV(Host));
    end;

    local procedure Txt2_PRTDocSV(var Host: TestPage "PRT Doc S V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocSV(var Host: TestPage "PRT Doc S V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocSV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocSV(Name: Text; var Host: TestPage "PRT Doc S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocSV(Host));
    end;

    local procedure Read2h_PRTDocSV(var Host: TestPage "PRT Doc S V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTDocSH(var Host: TestPage "PRT Doc S H"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocSH(var Host: TestPage "PRT Doc S H") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocSH(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocSH(Name: Text; var Host: TestPage "PRT Doc S H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocSH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocSH(Host));
    end;

    local procedure Txt2_PRTDocSH(var Host: TestPage "PRT Doc S H"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocSH(var Host: TestPage "PRT Doc S H") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocSH(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocSH(Name: Text; var Host: TestPage "PRT Doc S H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocSH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocSH(Host));
    end;

    local procedure Read2h_PRTDocSH(var Host: TestPage "PRT Doc S H"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTDocTV(var Host: TestPage "PRT Doc T V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocTV(var Host: TestPage "PRT Doc T V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocTV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocTV(Name: Text; var Host: TestPage "PRT Doc T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocTV(Host));
    end;

    local procedure Txt2_PRTDocTV(var Host: TestPage "PRT Doc T V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocTV(var Host: TestPage "PRT Doc T V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocTV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocTV(Name: Text; var Host: TestPage "PRT Doc T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocTV(Host));
    end;

    local procedure Read2h_PRTDocTV(var Host: TestPage "PRT Doc T V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTDocTH(var Host: TestPage "PRT Doc T H"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocTH(var Host: TestPage "PRT Doc T H") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocTH(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocTH(Name: Text; var Host: TestPage "PRT Doc T H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocTH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocTH(Host));
    end;

    local procedure Txt2_PRTDocTH(var Host: TestPage "PRT Doc T H"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocTH(var Host: TestPage "PRT Doc T H") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocTH(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocTH(Name: Text; var Host: TestPage "PRT Doc T H"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocTH(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocTH(Host));
    end;

    local procedure Read2h_PRTDocTH(var Host: TestPage "PRT Doc T H"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure Doc_S_V_Rnone_WA()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSV('after 1', Host, false);
        Read2_PRTDocSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rfirst_WA()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSV('after 1', Host, false);
        Read2_PRTDocSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rsecond_WA()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSV('after 1', Host, false);
        Read2_PRTDocSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rboth_WA()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSV(Host));
        Observer.Observe('before 2', Txt2_PRTDocSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSV('after 1', Host, false);
        Read2_PRTDocSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rnone_WA_P2First()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read2_PRTDocSV('after 2', Host, false);
        Read1_PRTDocSV('after 1', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rboth_WA_P2First()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSV(Host));
        Observer.Observe('before 2', Txt2_PRTDocSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read2_PRTDocSV('after 2', Host, false);
        Read1_PRTDocSV('after 1', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', 'r2 D;r2 D;c2 D;c2 ;');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_H_Rnone_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_H_Rfirst_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_H_Rsecond_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_H_Rboth_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSH(Host));
        Observer.Observe('before 2', Txt2_PRTDocSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_S_Rnone_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_S_Rfirst_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_S_Rsecond_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_S_Rboth_WA()
    var
        Host: TestPage "PRT Doc S H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSH(Host));
        Observer.Observe('before 2', Txt2_PRTDocSH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSH('after 1', Host, false);
        Read2_PRTDocSH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rnone_WA()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rnone_WB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rnone_WAB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rfirst_WA()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rfirst_WB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rfirst_WAB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rsecond_WA()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rsecond_WB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rsecond_WAB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rboth_WA()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTV(Host));
        Observer.Observe('before 2', Txt2_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rboth_WB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTV(Host));
        Observer.Observe('before 2', Txt2_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_V_Rboth_WAB()
    var
        Host: TestPage "PRT Doc T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTV(Host));
        Observer.Observe('before 2', Txt2_PRTDocTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTV('after 1', Host, false);
        Read2_PRTDocTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rnone_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rnone_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rnone_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rfirst_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rfirst_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rfirst_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rsecond_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rsecond_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rsecond_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rboth_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rboth_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_H_Rboth_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rnone_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rnone_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rnone_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rfirst_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rfirst_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rfirst_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rsecond_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rsecond_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rsecond_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rboth_WA()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rboth_WB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_T_S_Rboth_WAB()
    var
        Host: TestPage "PRT Doc T H";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocTH(Host));
        Observer.Observe('before 2', Txt2_PRTDocTH(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocTH('after 1', Host, false);
        Read2_PRTDocTH('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;
}

codeunit 94832 "PRT ListPlus Tests"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTLPSV(var Host: TestPage "PRT LP S V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTLPSV(var Host: TestPage "PRT LP S V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTLPSV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTLPSV(Name: Text; var Host: TestPage "PRT LP S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTLPSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTLPSV(Host));
    end;

    local procedure Txt2_PRTLPSV(var Host: TestPage "PRT LP S V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTLPSV(var Host: TestPage "PRT LP S V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTLPSV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTLPSV(Name: Text; var Host: TestPage "PRT LP S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTLPSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTLPSV(Host));
    end;

    local procedure Read2h_PRTLPSV(var Host: TestPage "PRT LP S V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTLPTV(var Host: TestPage "PRT LP T V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTLPTV(var Host: TestPage "PRT LP T V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTLPTV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTLPTV(Name: Text; var Host: TestPage "PRT LP T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTLPTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTLPTV(Host));
    end;

    local procedure Txt2_PRTLPTV(var Host: TestPage "PRT LP T V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTLPTV(var Host: TestPage "PRT LP T V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTLPTV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTLPTV(Name: Text; var Host: TestPage "PRT LP T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTLPTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTLPTV(Host));
    end;

    local procedure Read2h_PRTLPTV(var Host: TestPage "PRT LP T V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure LP_S_V_Rnone_WA()
    var
        Host: TestPage "PRT LP S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPSV('after 1', Host, false);
        Read2_PRTLPSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_S_V_Rfirst_WA()
    var
        Host: TestPage "PRT LP S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPSV('after 1', Host, false);
        Read2_PRTLPSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_S_V_Rsecond_WA()
    var
        Host: TestPage "PRT LP S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTLPSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPSV('after 1', Host, false);
        Read2_PRTLPSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_S_V_Rboth_WA()
    var
        Host: TestPage "PRT LP S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPSV(Host));
        Observer.Observe('before 2', Txt2_PRTLPSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPSV('after 1', Host, false);
        Read2_PRTLPSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rnone_WA()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rnone_WB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rnone_WAB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rfirst_WA()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rfirst_WB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rfirst_WAB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rsecond_WA()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rsecond_WB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rsecond_WAB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rboth_WA()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPTV(Host));
        Observer.Observe('before 2', Txt2_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rboth_WB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPTV(Host));
        Observer.Observe('before 2', Txt2_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure LP_T_V_Rboth_WAB()
    var
        Host: TestPage "PRT LP T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTLPTV(Host));
        Observer.Observe('before 2', Txt2_PRTLPTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTLPTV('after 1', Host, false);
        Read2_PRTLPTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;
}

codeunit 94833 "PRT Worksheet Tests"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTWSSV(var Host: TestPage "PRT WS S V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTWSSV(var Host: TestPage "PRT WS S V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTWSSV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTWSSV(Name: Text; var Host: TestPage "PRT WS S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTWSSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTWSSV(Host));
    end;

    local procedure Txt2_PRTWSSV(var Host: TestPage "PRT WS S V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTWSSV(var Host: TestPage "PRT WS S V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTWSSV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTWSSV(Name: Text; var Host: TestPage "PRT WS S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTWSSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTWSSV(Host));
    end;

    local procedure Read2h_PRTWSSV(var Host: TestPage "PRT WS S V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTWSTV(var Host: TestPage "PRT WS T V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTWSTV(var Host: TestPage "PRT WS T V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTWSTV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTWSTV(Name: Text; var Host: TestPage "PRT WS T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTWSTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTWSTV(Host));
    end;

    local procedure Txt2_PRTWSTV(var Host: TestPage "PRT WS T V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTWSTV(var Host: TestPage "PRT WS T V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTWSTV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTWSTV(Name: Text; var Host: TestPage "PRT WS T V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTWSTV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTWSTV(Host));
    end;

    local procedure Read2h_PRTWSTV(var Host: TestPage "PRT WS T V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure WS_S_V_Rnone_WA()
    var
        Host: TestPage "PRT WS S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSSV('after 1', Host, false);
        Read2_PRTWSSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_S_V_Rfirst_WA()
    var
        Host: TestPage "PRT WS S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSSV('after 1', Host, false);
        Read2_PRTWSSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_S_V_Rsecond_WA()
    var
        Host: TestPage "PRT WS S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTWSSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSSV('after 1', Host, false);
        Read2_PRTWSSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_S_V_Rboth_WA()
    var
        Host: TestPage "PRT WS S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSSV(Host));
        Observer.Observe('before 2', Txt2_PRTWSSV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSSV('after 1', Host, false);
        Read2_PRTWSSV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rnone_WA()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rnone_WB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rnone_WAB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rfirst_WA()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rfirst_WB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rfirst_WAB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rsecond_WA()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rsecond_WB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rsecond_WAB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rboth_WA()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSTV(Host));
        Observer.Observe('before 2', Txt2_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/TWO2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/TWO2/2;D/TWO2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rboth_WB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSTV(Host));
        Observer.Observe('before 2', Txt2_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code B".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/OLD2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/OLD2/2;D/OLD2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/OLD2;H2/D/OLD2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;

    [Test]
    procedure WS_T_V_Rboth_WAB()
    var
        Host: TestPage "PRT WS T V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTWSTV(Host));
        Observer.Observe('before 2', Txt2_PRTWSTV(Host));
        Observer.Observe('before log', Log.Take());
        Host."Code AB".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTWSTV('after 1', Host, false);
        Read2_PRTWSTV('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/TWO2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/NEW2;H2/D/NEW2;');
        Observer.Verify();
    end;
}

codeunit 94834 "PRT Reporter Cells"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTReporterCard(var Host: TestPage "PRT Reporter Card"): Text
    begin
        exit(Host.Always.Book.Value() + '/' + Host.Always."Group Code".Value() + '/' + Host.Always.Qty.Value());
    end;

    local procedure Rows1_PRTReporterCard(var Host: TestPage "PRT Reporter Card") Rows: Text
    begin
        if Host.Always.First() then
            repeat
                Rows += Txt1_PRTReporterCard(Host) + ';';
            until not Host.Always.Next();
    end;

    local procedure Read1_PRTReporterCard(Name: Text; var Host: TestPage "PRT Reporter Card"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.Always.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.Always.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTReporterCard(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTReporterCard(Host));
    end;

    local procedure Txt2_PRTReporterCard(var Host: TestPage "PRT Reporter Card"): Text
    begin
        exit(Host.Shown.Book.Value() + '/' + Host.Shown."Group Code".Value() + '/' + Host.Shown.Qty.Value());
    end;

    local procedure Rows2_PRTReporterCard(var Host: TestPage "PRT Reporter Card") Rows: Text
    begin
        if Host.Shown.First() then
            repeat
                Rows += Txt2_PRTReporterCard(Host) + ';';
            until not Host.Shown.Next();
    end;

    local procedure Read2_PRTReporterCard(Name: Text; var Host: TestPage "PRT Reporter Card"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.Shown.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.Shown.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTReporterCard(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTReporterCard(Host));
    end;

    local procedure Read2h_PRTReporterCard(var Host: TestPage "PRT Reporter Card"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.Shown.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.Shown.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure A_AlwaysVisiblePart()
    var
        Host: TestPage "PRT Reporter Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTReporterCard('after 1', Host, false);
        Read2_PRTReporterCard('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure B_PartShownByDrillDown()
    var
        Host: TestPage "PRT Reporter Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read2_PRTReporterCard('after 2', Host, false);
        Read1_PRTReporterCard('after 1', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure C_PartReadBeforeEdit()
    var
        Host: TestPage "PRT Reporter Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before', Txt1_PRTReporterCard(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTReporterCard('after 1', Host, false);
        Read2_PRTReporterCard('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure D_ShownPartReadBeforeEdit()
    var
        Host: TestPage "PRT Reporter Card";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Host.ShowBooks.DrillDown();
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before', Txt2_PRTReporterCard(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read2_PRTReporterCard('after 2', Host, false);
        Read1_PRTReporterCard('after 1', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('before', 'B/OLD2/2');
        Observer.Expect('before log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;
}

codeunit 94835 "PRT Extra Cells"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTCardSV(var Host: TestPage "PRT Card S V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTCardSV(var Host: TestPage "PRT Card S V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTCardSV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTCardSV(Name: Text; var Host: TestPage "PRT Card S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTCardSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTCardSV(Host));
    end;

    local procedure Txt2_PRTCardSV(var Host: TestPage "PRT Card S V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTCardSV(var Host: TestPage "PRT Card S V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTCardSV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTCardSV(Name: Text; var Host: TestPage "PRT Card S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTCardSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTCardSV(Host));
    end;

    local procedure Read2h_PRTCardSV(var Host: TestPage "PRT Card S V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTDocSV(var Host: TestPage "PRT Doc S V"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocSV(var Host: TestPage "PRT Doc S V") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocSV(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocSV(Name: Text; var Host: TestPage "PRT Doc S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocSV(Host));
    end;

    local procedure Txt2_PRTDocSV(var Host: TestPage "PRT Doc S V"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocSV(var Host: TestPage "PRT Doc S V") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocSV(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocSV(Name: Text; var Host: TestPage "PRT Doc S V"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocSV(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocSV(Host));
    end;

    local procedure Read2h_PRTDocSV(var Host: TestPage "PRT Doc S V"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTCardPlain(var Host: TestPage "PRT Card Plain"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTCardPlain(var Host: TestPage "PRT Card Plain") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTCardPlain(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTCardPlain(Name: Text; var Host: TestPage "PRT Card Plain"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTCardPlain(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTCardPlain(Host));
    end;

    local procedure Txt2_PRTCardPlain(var Host: TestPage "PRT Card Plain"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTCardPlain(var Host: TestPage "PRT Card Plain") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTCardPlain(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTCardPlain(Name: Text; var Host: TestPage "PRT Card Plain"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTCardPlain(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTCardPlain(Host));
    end;

    local procedure Read2h_PRTCardPlain(var Host: TestPage "PRT Card Plain"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    local procedure Txt1_PRTDocPlain(var Host: TestPage "PRT Doc Plain"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocPlain(var Host: TestPage "PRT Doc Plain") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocPlain(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocPlain(Name: Text; var Host: TestPage "PRT Doc Plain"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocPlain(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocPlain(Host));
    end;

    local procedure Txt2_PRTDocPlain(var Host: TestPage "PRT Doc Plain"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocPlain(var Host: TestPage "PRT Doc Plain") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocPlain(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocPlain(Name: Text; var Host: TestPage "PRT Doc Plain"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocPlain(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocPlain(Host));
    end;

    local procedure Read2h_PRTDocPlain(var Host: TestPage "PRT Doc Plain"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure Card_S_V_Rnone_WA_AfterParts()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('after 1 part', Txt1_PRTCardSV(Host));
        Observer.Observe('after 1 log', Log.Take());
        Observer.Observe('after 2 part', Txt2_PRTCardSV(Host));
        Observer.Observe('after 2 log', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Card_S_V_Rnone_WA_AfterRowsOfFirst()
    var
        Host: TestPage "PRT Card S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('after 1 part', Txt1_PRTCardSV(Host));
        Observer.Observe('after 1 log', Log.Take());
        Observer.Observe('after 1 rows', Rows1_PRTCardSV(Host));
        Observer.Observe('after 1 rows log', Log.Take());
        Observer.Observe('after 2 part', Txt2_PRTCardSV(Host));
        Observer.Observe('after 2 log', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 rows log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rnone_WA_AfterParts()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('after 1 part', Txt1_PRTDocSV(Host));
        Observer.Observe('after 1 log', Log.Take());
        Observer.Observe('after 2 part', Txt2_PRTDocSV(Host));
        Observer.Observe('after 2 log', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure Doc_S_V_Rnone_WA_AfterRowsOfFirst()
    var
        Host: TestPage "PRT Doc S V";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Observer.Observe('after 1 part', Txt1_PRTDocSV(Host));
        Observer.Observe('after 1 log', Log.Take());
        Observer.Observe('after 1 rows', Rows1_PRTDocSV(Host));
        Observer.Observe('after 1 rows log', Log.Take());
        Observer.Observe('after 2 part', Txt2_PRTDocSV(Host));
        Observer.Observe('after 2 log', Log.Take());
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 1 rows log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', '');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_Rnone_WA()
    var
        Host: TestPage "PRT Card Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardPlain('after 1', Host, false);
        Read2_PRTCardPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_Rfirst_WA()
    var
        Host: TestPage "PRT Card Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardPlain(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardPlain('after 1', Host, false);
        Read2_PRTCardPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_Rsecond_WA()
    var
        Host: TestPage "PRT Card Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTCardPlain(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardPlain('after 1', Host, false);
        Read2_PRTCardPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_Rboth_WA()
    var
        Host: TestPage "PRT Card Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTCardPlain(Host));
        Observer.Observe('before 2', Txt2_PRTCardPlain(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTCardPlain('after 1', Host, false);
        Read2_PRTCardPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocPlain_Rnone_WA()
    var
        Host: TestPage "PRT Doc Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocPlain('after 1', Host, false);
        Read2_PRTDocPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocPlain_Rfirst_WA()
    var
        Host: TestPage "PRT Doc Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocPlain(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocPlain('after 1', Host, false);
        Read2_PRTDocPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocPlain_Rsecond_WA()
    var
        Host: TestPage "PRT Doc Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocPlain(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocPlain('after 1', Host, false);
        Read2_PRTDocPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocPlain_Rboth_WA()
    var
        Host: TestPage "PRT Doc Plain";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocPlain(Host));
        Observer.Observe('before 2', Txt2_PRTDocPlain(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocPlain('after 1', Host, false);
        Read2_PRTDocPlain('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o2;r1 B;r1 B;c1 B;r2 B;r2 B;c2 B;r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r2 B;r2 D;r2 B;r2 B;c2 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;
}

codeunit 94837 "PRT NB DocSame"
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
        AddLineB('H1', 'B', 'TWO1', 1);
        AddLineB('H2', 'B', 'TWO2', 2);
        AddLineB('H2', 'D', 'TWO2', 3);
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

    local procedure AddLineB(HeadNo: Code[20]; Book: Code[10]; GroupCode: Code[20]; Qty: Integer)
    var
        Line: Record "PRT Line B";
    begin
        Line."Head No." := HeadNo;
        Line.Book := Book;
        Line."Group Code" := GroupCode;
        Line.Qty := Qty;
        Line.Insert();
    end;

    local procedure Stored() Result: Text
    var
        Line: Record "PRT Line";
        LineB: Record "PRT Line B";
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Head No." + '/' + Line.Book + '/' + Line."Group Code" + ';';
            until Line.Next() = 0;
        Result += '|';
        if LineB.FindSet() then
            repeat
                Result += LineB."Head No." + '/' + LineB.Book + '/' + LineB."Group Code" + ';';
            until LineB.Next() = 0;
    end;

    local procedure Txt1_PRTDocSame(var Host: TestPage "PRT Doc Same"): Text
    begin
        exit(Host.P1.Book.Value() + '/' + Host.P1."Group Code".Value() + '/' + Host.P1.Qty.Value());
    end;

    local procedure Rows1_PRTDocSame(var Host: TestPage "PRT Doc Same") Rows: Text
    begin
        if Host.P1.First() then
            repeat
                Rows += Txt1_PRTDocSame(Host) + ';';
            until not Host.P1.Next();
    end;

    local procedure Read1_PRTDocSame(Name: Text; var Host: TestPage "PRT Doc Same"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P1.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P1.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt1_PRTDocSame(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows1_PRTDocSame(Host));
    end;

    local procedure Txt2_PRTDocSame(var Host: TestPage "PRT Doc Same"): Text
    begin
        exit(Host.P2.Book.Value() + '/' + Host.P2."Group Code".Value() + '/' + Host.P2.Qty.Value());
    end;

    local procedure Rows2_PRTDocSame(var Host: TestPage "PRT Doc Same") Rows: Text
    begin
        if Host.P2.First() then
            repeat
                Rows += Txt2_PRTDocSame(Host) + ';';
            until not Host.P2.Next();
    end;

    local procedure Read2_PRTDocSame(Name: Text; var Host: TestPage "PRT Doc Same"; Hidden: Boolean)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        if Hidden then begin
            asserterror Dummy := Host.P2.Book.Value();
            Observer.ObserveError(Name + ' part');
            asserterror DummyB := Host.P2.First();
            Observer.ObserveError(Name + ' rows');
            exit;
        end;
        Observer.Observe(Name + ' part', Txt2_PRTDocSame(Host));
        Observer.Observe(Name + ' log', Log.Take());
        Observer.Observe(Name + ' rows', Rows2_PRTDocSame(Host));
    end;

    local procedure Read2h_PRTDocSame(var Host: TestPage "PRT Doc Same"; Name: Text)
    var
        Dummy: Text;
        DummyB: Boolean;
    begin
        asserterror Dummy := Host.P2.Book.Value();
        Observer.ObserveError(Name + ' part');
        asserterror DummyB := Host.P2.First();
        Observer.ObserveError(Name + ' rows');
    end;

    [Test]
    procedure DocSame_Rnone_WA()
    var
        Host: TestPage "PRT Doc Same";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSame('after 1', Host, false);
        Read2_PRTDocSame('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocSame_Rfirst_WA()
    var
        Host: TestPage "PRT Doc Same";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSame(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSame('after 1', Host, false);
        Read2_PRTDocSame('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocSame_Rsecond_WA()
    var
        Host: TestPage "PRT Doc Same";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 2', Txt2_PRTDocSame(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSame('after 1', Host, false);
        Read2_PRTDocSame('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;

    [Test]
    procedure DocSame_Rboth_WA()
    var
        Host: TestPage "PRT Doc Same";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Filter.SetFilter("No.", 'H2');
        Observer.Observe('open log', Log.Take());
        Observer.Observe('before 1', Txt1_PRTDocSame(Host));
        Observer.Observe('before 2', Txt2_PRTDocSame(Host));
        Observer.Observe('before log', Log.Take());
        Host."Group Code".SetValue('NEW2');
        Observer.Observe('setvalue log', Log.Take());
        Read1_PRTDocSame('after 1', Host, false);
        Read2_PRTDocSame('after 2', Host, false);
        Host.Close();
        Observer.Observe('stored', Stored());
        Observer.Expect('open log', 'o1;o1;r1 B;r1 B;c1 B;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('before 1', 'B/OLD2/2');
        Observer.Expect('before 2', 'B/OLD2/2');
        Observer.Expect('before log', '');
        Observer.Expect('setvalue log', 'r1 B;r1 D;r1 B;r1 B;c1 B;r1 B;r1 D;r1 B;r1 B;c1 B;');
        Observer.Expect('after 1 part', 'B/NEW2/2');
        Observer.Expect('after 1 log', '');
        Observer.Expect('after 1 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('after 2 part', 'B/NEW2/2');
        Observer.Expect('after 2 log', 'r1 D;r1 D;c1 D;c1 ;');
        Observer.Expect('after 2 rows', 'B/NEW2/2;D/NEW2/3;//0;');
        Observer.Expect('stored', 'H1/B/OLD1;H2/B/NEW2;H2/D/NEW2;|H1/B/TWO1;H2/B/TWO2;H2/D/TWO2;');
        Observer.Verify();
    end;
}
