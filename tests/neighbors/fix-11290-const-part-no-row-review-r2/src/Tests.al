table 77350 "NB R2 Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 77351 "NB R2 Line"
{
    fields
    {
        field(1; Head; Code[10]) { }
        field(2; "No."; Code[10]) { }
        field(3; Qty; Decimal) { }
    }
    keys { key(PK; Head, "No.") { Clustered = true; } }
}

page 77350 "NB R2 NoDel"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77351 "NB R2 NoIns"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77352 "NB R2 NoInsCard"
{
    PageType = CardPart;
    SourceTable = "NB R2 Line";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            group(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77353 "NB R2 ReadOnly"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77354 "NB R2 View"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    SourceTableView = where(Qty = const(0));
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77355 "NB R2 TmpOpen"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Head := 'H1';
        Rec."No." := 'T1';
        Rec.Insert();
    end;
}

page 77356 "NB R2 TmpProc"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Head := 'H1';
        Rec."No." := 'T1';
        Rec.Insert();
    end;

    procedure Fill()
    begin
    end;
}

page 77357 "NB R2 Plain"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77358 "NB R2 Sub"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77359 "NB R2 Ext"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77360 "NB R2 Empty"
{
    PageType = ListPart;
    SourceTable = "NB R2 Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 77361 "NB R2 Prov Card"
{
    PageType = CardPart;
    SourceTable = "NB R2 Line";
    layout
    {
        area(Content)
        {
            group(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77362 "NB R2 Typed Card"
{
    PageType = CardPart;
    SourceTable = "NB R2 Line";
    layout
    {
        area(Content)
        {
            group(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 77370 "NB R2 Card"
{
    PageType = Card;
    SourceTable = "NB R2 Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(NoDel; "NB R2 NoDel")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(NoInsCard; "NB R2 NoInsCard")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(TmpOpen; "NB R2 TmpOpen")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Plain; "NB R2 Plain")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Sub; "NB R2 Sub")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Ext; "NB R2 Ext")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Empty; "NB R2 Empty")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Typed; "NB R2 Typed Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77372 "NB R2 Kept"
{
    PageType = Card;
    SourceTable = "NB R2 Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(NoIns; "NB R2 NoIns")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(ReadOnly; "NB R2 ReadOnly")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(View; "NB R2 View")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(TmpProc; "NB R2 TmpProc")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77371 "NB R2 Prov Host"
{
    PageType = Card;
    SourceTable = "NB R2 Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Source; "NB R2 Prov Card")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Follower; "NB R2 NoDel")
            {
                ApplicationArea = All;
                Provider = Source;
                SubPageLink = "No." = field("No.");
            }
        }
    }
}

pageextension 77350 "NB R2 Ext Ext" extends "NB R2 Ext"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}

codeunit 77351 "NB R2 Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB R2 Sub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Read(var Rec: Record "NB R2 Line")
    begin
    end;
}

codeunit 77350 "NB R2 Tests"
{
    Subtype = Test;

    local procedure Lines()
    var
        Line: Record "NB R2 Line";
        Head: Record "NB R2 Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Line.Head := 'H1';
        Line."No." := 'L1';
        Line.Insert();
    end;

    local procedure Check(Got: Boolean; Want: Boolean)
    begin
        if Got <> Want then
            Error('Got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Props_DeleteNotAllowed_List()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.NoDel.First(), false);
    end;

    [Test]
    procedure Props_InsertNotAllowed_List_KeepsMain()
    var
        TP: TestPage "NB R2 Kept";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.NoIns.First(), true);
    end;

    [Test]
    procedure Props_InsertNotAllowed_Card()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.NoInsCard.First(), false);
    end;

    [Test]
    procedure Props_NotEditable_KeepsMain()
    var
        TP: TestPage "NB R2 Kept";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.ReadOnly.First(), true);
    end;

    [Test]
    procedure Props_View_KeepsMain()
    var
        TP: TestPage "NB R2 Kept";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.View.First(), true);
    end;

    [Test]
    procedure Props_TemporaryFilledByTrigger()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.TmpOpen.First(), false);
    end;

    [Test]
    procedure Props_TemporaryWithProcedure_KeepsMain()
    var
        TP: TestPage "NB R2 Kept";
        Line: Record "NB R2 Line";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.TmpProc.First(), true);
    end;

    [Test]
    procedure TypedLineLast_Plain()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Plain.Qty.SetValue(5);
        Check(TP.Plain.Last(), true);
    end;

    [Test]
    procedure TypedLineLast_Sub()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Sub.Qty.SetValue(5);
        Check(TP.Sub.Last(), false);
    end;

    [Test]
    procedure TypedLineLast_Ext()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Ext.Qty.SetValue(5);
        Check(TP.Ext.Last(), false);
    end;

    [Test]
    procedure TypedLineLast_Empty()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Empty.Qty.SetValue(5);
        Check(TP.Empty.Last(), false);
    end;

    [Test]
    procedure Typed_SecondBlankKeyLine_CloseRaises()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Plain.Qty.SetValue(1);
        TP.Plain.Next();
        TP.Plain.Qty.SetValue(2);
        asserterror TP.Close();
        Check(Line.Count() = 1, true);
    end;

    [Test]
    procedure Provider_CardPartEditable_NoMatchingLine_KeepsMain()
    var
        TP: TestPage "NB R2 Prov Host";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        Check(TP.Source.Qty.Editable(), true);
    end;
}

codeunit 77352 "NB R2 Refused Tests"
{
    Subtype = Test;

    local procedure Lines()
    var
        Line: Record "NB R2 Line";
        Head: Record "NB R2 Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Line.Head := 'H1';
        Line."No." := 'L1';
        Line.Insert();
    end;

    local procedure Check(Got: Boolean; Want: Boolean)
    begin
        if Got <> Want then
            Error('Got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Typed_KeyOnStoredLine_List()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Plain.Qty.SetValue(5);
        TP.Plain."No.".SetValue('K9');
        TP.Plain.First();
        Line.Get('', 'K9');
    end;

    [Test]
    procedure Typed_KeyOnStoredLine_Card()
    var
        TP: TestPage "NB R2 Card";
        Line: Record "NB R2 Line";
    begin
        Line.DeleteAll();
        TP.OpenEdit();
        TP.Typed.New();
        TP.Typed.Qty.SetValue(5);
        TP.Typed."No.".SetValue('K9');
        TP.Typed.Next();
    end;
}
