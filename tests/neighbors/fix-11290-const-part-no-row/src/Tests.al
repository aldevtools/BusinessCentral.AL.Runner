table 77300 "NB CN Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 77301 "NB CN Line"
{
    fields
    {
        field(1; Head; Code[10]) { }
        field(2; "No."; Code[10]) { }
        field(3; Qty; Decimal) { }
    }
    keys { key(PK; Head, "No.") { Clustered = true; } }
}

page 77300 "NB CN Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Note: Text;
}

page 77301 "NB CN Card Part"
{
    PageType = CardPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            group(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    var
        Note: Text;
}

page 77302 "NB CN Find Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    var
        Note: Text;
}

page 77303 "NB CN Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(CCst; "NB CN Card Part")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(CCstN; "NB CN Card Part")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('ZZ');
            }
            part(CTrue; "NB CN Card Part")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('ZZ');
                Editable = true;
            }
            part(Flt; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = filter('H1');
            }
            part(Find; "NB CN Find Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(En; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
                Enabled = Flag;
            }
            part(CstEn; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
                Enabled = true;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        Flag: Boolean;
}

page 77304 "NB CN Doc"
{
    PageType = Document;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77305 "NB CN Plus"
{
    PageType = ListPlus;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(CCstN; "NB CN Card Part")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('ZZ');
            }
        }
    }
}

page 77306 "NB CN NoSrc"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(CCstN; "NB CN Card Part")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('ZZ');
            }
            part(UTrue; "NB CN Card Part")
            {
                ApplicationArea = All;
                Editable = true;
            }
            part(UEn; "NB CN Card Part")
            {
                ApplicationArea = All;
                Enabled = true;
            }
        }
    }
}

table 77302 "NB CN Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Msg; Text[50]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    procedure Add(NewMsg: Text)
    begin
        "Entry No." := 0;
        Msg := CopyStr(NewMsg, 1, MaxStrLen(Msg));
        Insert();
    end;
}

page 77310 "NB CN Get Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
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

    trigger OnAfterGetRecord()
    var
        Log: Record "NB CN Log";
    begin
        Log.Add('OnAfterGetRecord');
    end;
}

page 77311 "NB CN Curr Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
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
    var
        Log: Record "NB CN Log";
    begin
        Log.Add('OnAfterGetCurrRecord');
    end;
}

page 77312 "NB CN New Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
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

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Record "NB CN Log";
    begin
        Log.Add('OnNewRecord');
    end;
}

page 77313 "NB CN Code Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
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

    procedure CurrentNo(): Code[10]
    begin
        exit(Rec."No.");
    end;
}

page 77314 "NB CN Get Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Get Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77315 "NB CN Curr Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Curr Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77316 "NB CN New Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN New Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77317 "NB CN Code Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Code Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Record "NB CN Log";
                begin
                    Log.Add(CurrPage.Cst.Page.CurrentNo());
                end;
            }
        }
    }
}

page 77318 "NB CN Prov Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
            part(Det; "NB CN Code Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = field(Head), "No." = field("No.");
                Provider = Cst;
            }
        }
    }
}

page 77319 "NB CN Open Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Record "NB CN Log";
    begin
        Log.Add(Format(Rec.Count()));
    end;
}

page 77320 "NB CN Close Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnClosePage()
    var
        Log: Record "NB CN Log";
    begin
        Log.Add(Rec."No.");
    end;
}

page 77321 "NB CN Ext Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
}

pageextension 77300 "NB CN Ext Lines Ext" extends "NB CN Ext Lines"
{
    trigger OnAfterGetRecord()
    var
        Log: Record "NB CN Log";
    begin
        Log.Add('ext');
    end;
}

page 77323 "NB CN Open Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Open Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77324 "NB CN Close Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Close Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77325 "NB CN Ext Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Ext Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

page 77327 "NB CN Query Lines"
{
    PageType = ListPart;
    SourceTable = "NB CN Line";
    layout
    {
        area(Content)
        {
            repeater(Rep)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Record "NB CN Log";
    begin
        Log.Add(Rec."No.");
        exit(true);
    end;
}

page 77328 "NB CN Query Card"
{
    PageType = Card;
    SourceTable = "NB CN Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Cst; "NB CN Query Lines")
            {
                ApplicationArea = All;
                SubPageLink = Head = const('H1');
            }
        }
    }
}

codeunit 77300 "NB CN Tests"
{
    Subtype = Test;

    local procedure Lines()
    var
        Line: Record "NB CN Line";
        Head: Record "NB CN Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Line.Head := 'H1';
        Line."No." := 'L1';
        Line.Insert();
    end;

    local procedure WithHead()
    var
        Head: Record "NB CN Head";
    begin
        Head."No." := 'H1';
        Head.Insert();
    end;

    local procedure Check(Got: Boolean; Want: Boolean)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure NoHost_OpenEdit_List()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.First(), false);
    end;

    [Test]
    procedure NoHost_OpenView_CardPart()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenView();
        Check(TP.CCst.First(), false);
    end;

    [Test]
    procedure NoHost_OpenEdit_CardPartEditable()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CCst.Qty.Editable(), false);
    end;

    [Test]
    procedure NoHost_OpenEdit_EnabledTrue()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CstEn.First(), false);
    end;

    [Test]
    procedure NoHost_Document()
    var
        TP: TestPage "NB CN Doc";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.First(), false);
    end;

    // Outside this fix: BC 28.5 answers No, main and head answer Yes (issue #11450).
    [Test]
    procedure NoHost_FilterLink()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Flt.First(), false);
    end;

    [Test]
    procedure NoHost_OnFindRecord()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Find.First(), false);
    end;

    // Outside this fix: BC 28.5 answers No, main and head answer Yes (issue #11450).
    [Test]
    procedure NoHost_EnabledExpression()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.En.First(), false);
    end;

    // Outside this fix: BC 28.5 answers No, main and head answer Yes (issue #11450).
    [Test]
    procedure NoHost_ListPlus()
    var
        TP: TestPage "NB CN Plus";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.First(), false);
    end;

    [Test]
    procedure NoHost_PageRunTrap()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.Trap();
        Page.Run(Page::"NB CN Card");
        Check(TP.Cst.First(), false);
    end;

    [Test]
    procedure NoHost_ThenHostTyped()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        asserterror TP."No.".SetValue('H9');
    end;

    [Test]
    procedure NoHost_ThenHostNew()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        TP.New();
        TP."No.".SetValue('H9');
        Check(TP.Cst.First(), true);
    end;

    [Test]
    procedure NoHost_PartNew()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.New();
        TP.Cst."No.".SetValue('L2');
        TP.Cst.Qty.SetValue(1);
        Check(TP.Cst.First(), false);
    end;

    [Test]
    procedure NoHost_PartFilterText()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        if TP.Cst.Filter.GetFilter(Head) <> '' then
            Error('filter [%1]', TP.Cst.Filter.GetFilter(Head));
    end;

    [Test]
    procedure Host_Row()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        WithHead();
        TP.OpenEdit();
        Check(TP.Cst.First(), true);
        Check(TP.CCst.Qty.Editable(), true);
    end;

    [Test]
    procedure OpenNew_Row()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenNew();
        Check(TP.Cst.First(), true);
    end;

    [Test]
    procedure NoRow_OpenEdit_CardPart()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        WithHead();
        TP.OpenEdit();
        Check(TP.CCstN.Qty.Editable(), false);
    end;

    [Test]
    procedure NoRow_OpenEdit_EditableTrue()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        WithHead();
        TP.OpenEdit();
        Check(TP.CTrue.Qty.Editable(), false);
    end;

    [Test]
    procedure NoRow_PageVariable()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        WithHead();
        TP.OpenEdit();
        Check(TP.CCstN.Note.Editable(), true);
    end;

    [Test]
    procedure NoRow_Enabled()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        WithHead();
        TP.OpenEdit();
        Check(TP.CCstN.Qty.Enabled(), true);
    end;

    // Outside this fix: BC 28.5 answers No, main and head answer Yes (issue #11450).
    [Test]
    procedure NoRow_ListPlus()
    var
        TP: TestPage "NB CN Plus";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CCstN.Qty.Editable(), false);
    end;

    [Test]
    procedure NoRow_NoSrc_OpenView()
    var
        TP: TestPage "NB CN NoSrc";
    begin
        Lines();
        TP.OpenView();
        Check(TP.CCstN.Qty.Editable(), false);
    end;

    [Test]
    procedure NoRow_NoSrc_Unlinked_EditableTrue()
    var
        TP: TestPage "NB CN NoSrc";
    begin
        Lines();
        DeleteLines();
        TP.OpenEdit();
        Check(TP.UTrue.Qty.Editable(), false);
    end;

    // Outside this fix: BC 28.5 answers No, main and head answer Yes (issue #11450).
    [Test]
    procedure NoRow_NoSrc_Unlinked_EnabledTrue()
    var
        TP: TestPage "NB CN NoSrc";
    begin
        Lines();
        DeleteLines();
        TP.OpenEdit();
        Check(TP.UEn.Qty.Editable(), false);
    end;

    local procedure Logged(Msg: Text): Integer
    var
        Log: Record "NB CN Log";
    begin
        Log.SetRange(Msg, Msg);
        exit(Log.Count());
    end;

    local procedure NoLog()
    var
        Log: Record "NB CN Log";
    begin
        Log.DeleteAll();
    end;

    [Test]
    procedure NoHost_Untouched()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        TP.Close();
    end;

    [Test]
    procedure NoHost_GetRecordUntouched()
    var
        TP: TestPage "NB CN Get Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        Check(Logged('OnAfterGetRecord') = 0, true);
    end;

    [Test]
    procedure NoHost_GetCurrRecordRuns()
    var
        TP: TestPage "NB CN Curr Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        Check(Logged('OnAfterGetCurrRecord') > 0, true);
    end;

    [Test]
    procedure NoHost_NewRecordRuns()
    var
        TP: TestPage "NB CN New Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        Check(Logged('OnNewRecord') > 0, true);
    end;

    [Test]
    procedure NoHost_HostCodeReadsPart()
    var
        TP: TestPage "NB CN Code Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        TP.ReadPart.Invoke();
        Check(Logged('') = 1, true);
    end;

    // Outside this fix: BC 28.5 answers No, main and head answer Yes (issue #11450).
    [Test]
    procedure NoHost_ProviderPart()
    var
        TP: TestPage "NB CN Prov Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Det.First(), false);
    end;

    [Test]
    procedure NoHost_OpenPageTrigger()
    var
        TP: TestPage "NB CN Open Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        Check(Logged('1') = 1, true);
    end;

    [Test]
    procedure NoHost_ClosePageTrigger()
    var
        TP: TestPage "NB CN Close Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        TP.Close();
        Check(Logged('') = 1, true);
    end;

    [Test]
    procedure NoHost_ExtTriggerUntouched()
    var
        TP: TestPage "NB CN Ext Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        Check(Logged('ext') = 0, true);
    end;

    [Test]
    procedure NoHost_QueryClosePageTrigger()
    var
        TP: TestPage "NB CN Query Card";
    begin
        Lines();
        NoLog();
        TP.OpenEdit();
        TP.Close();
        Check(Logged('') = 1, true);
    end;

    [Test]
    procedure NoHost_SetValueList()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.Qty.SetValue(5);
        Check(TP.Cst.First(), true);
        Check(TP.Cst.Qty.AsDecimal() = 5, true);
        Check(Line.Get('', ''), true);
        Line.Get('H1', 'L1');
        Check(Line.Qty = 0, true);
    end;

    [Test]
    procedure NoHost_SetValueCard()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        asserterror TP.CCst.Qty.SetValue(5);
        Line.Get('H1', 'L1');
        Check(Line.Qty = 0, true);
        Check(Line.Get('', ''), true);
    end;

    [Test]
    procedure NoHost_LateLine()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        DeleteLines();
        TP.OpenEdit();
        Lines();
        Check(TP.Cst.First(), false);
    end;

    [Test]
    procedure NoHost_ListLast()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.Last(), false);
    end;

    [Test]
    procedure NoHost_ListNext()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.Next(), false);
    end;

    [Test]
    procedure NoHost_ListGoToKey()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.GoToKey('H1', 'L1'), false);
    end;

    [Test]
    procedure NoHost_CardLast()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CCst.Last(), false);
    end;

    [Test]
    procedure NoHost_CardNext()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CCst.Next(), true);
    end;

    [Test]
    procedure NoHost_CardGoToKey()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CCst.GoToKey('H1', 'L1'), true);
    end;

    [Test]
    procedure NoHost_UpdateSaves()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.New();
        TP.Cst.Qty.SetValue(5);
        TP.Upd.Invoke();
        Check(Line.Get('', ''), true);
        Check(Line.Qty = 5, true);
        Check(TP.Cst.Qty.AsDecimal() = 0, true);
    end;

    [Test]
    procedure NoHost_RunWithRecord()
    var
        TP: TestPage "NB CN Card";
        Head: Record "NB CN Head";
    begin
        Lines();
        TP.Trap();
        Page.Run(Page::"NB CN Card", Head);
        Check(TP.Cst.First(), false);
    end;

    [Test]
    procedure NoHost_GainedHost()
    var
        TP: TestPage "NB CN Curr Card";
    begin
        Lines();
        TP.OpenEdit();
        WithHead();
        Check(TP.First(), true);
        Check(TP.Cst.First(), true);
    end;

    [Test]
    procedure NoRow_OpenNew_Editable()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenNew();
        Check(TP.CCstN.Qty.Editable(), false);
    end;

    [Test]
    procedure NoRow_PageRun_Editable()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.Trap();
        Page.Run(Page::"NB CN Card");
        Check(TP.CCstN.Qty.Editable(), false);
    end;

    local procedure DeleteLines()
    var
        Line: Record "NB CN Line";
    begin
        Line.DeleteAll();
    end;
}

// A main binary refuses some of these, and every later test of the same codeunit is then flagged. Their own codeunit
// keeps that out of the tests above.
codeunit 77349 "NB CN Typed Tests"
{
    Subtype = Test;

    local procedure Lines()
    var
        Line: Record "NB CN Line";
        Head: Record "NB CN Head";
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
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure NoHost_ListKeyTypedFirst()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst."No.".SetValue('L2');
        Check(TP.Cst.First(), false);
        Check(Line.Get('', 'L2'), false);
    end;

    [Test]
    procedure NoHost_ListKeyTypedLast()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst."No.".SetValue('L2');
        Check(TP.Cst.Last(), true);
        TP.Cst."No.".AssertEquals('L2');
        Check(Line.Get('', 'L2'), true);
    end;

    [Test]
    procedure NoHost_NewKeyedGoToKey()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.New();
        TP.Cst."No.".SetValue('L2');
        TP.Cst.Qty.SetValue(5);
        Check(TP.Cst.GoToKey('', 'L2'), false);
        TP.Cst."No.".AssertEquals('L2');
        Line.Get('', 'L2');
        Line.TestField(Qty, 5);
    end;

    [Test]
    procedure NoHost_NewKeyedGoToKey_Curr()
    var
        TP: TestPage "NB CN Curr Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.New();
        TP.Cst."No.".SetValue('L2');
        TP.Cst.Qty.SetValue(5);
        Check(TP.Cst.GoToKey('', 'L2'), false);
        TP.Cst."No.".AssertEquals('');
        Line.Get('', 'L2');
        Line.TestField(Qty, 5);
    end;

    [Test]
    procedure NoHost_NewKeyOnlyGoToKey()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.New();
        TP.Cst."No.".SetValue('L2');
        Check(TP.Cst.GoToKey('', 'L2'), false);
        TP.Cst."No.".AssertEquals('');
        Check(Line.Get('', 'L2'), true);
    end;

    [Test]
    procedure NoHost_ListKeyTypedGoToKey()
    var
        TP: TestPage "NB CN Card";
        Line: Record "NB CN Line";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst."No.".SetValue('L2');
        Check(TP.Cst.GoToKey('H1', 'L1'), false);
        TP.Cst."No.".AssertEquals('L2');
        Check(Line.Get('', 'L2'), true);
    end;

    [Test]
    procedure NoHost_ListKeyTypedLast_Curr()
    var
        TP: TestPage "NB CN Curr Card";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst."No.".SetValue('L2');
        Check(TP.Cst.Last(), false);
        TP.Cst."No.".AssertEquals('');
    end;

    [Test]
    procedure NoHost_SecondBlankLine()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.Qty.SetValue(5);
        Check(TP.Cst.Next(), true);
        TP.Cst.Qty.SetValue(6);
    end;

    [Test]
    procedure NoHost_SecondBlankLineClose()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        TP.Cst.Qty.SetValue(5);
        Check(TP.Cst.Next(), true);
        TP.Cst.Qty.SetValue(6);
        asserterror TP.Close();
        if StrPos(GetLastErrorText(), 'already exists') = 0 then
            Error(GetLastErrorText());
    end;
}
