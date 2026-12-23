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

    [Test]
    procedure NoHost_FilterLink()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Flt.First(), true);
    end;

    [Test]
    procedure NoHost_OnFindRecord()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Find.First(), true);
    end;

    [Test]
    procedure NoHost_EnabledExpression()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.En.First(), true);
    end;

    [Test]
    procedure NoHost_ListPlus()
    var
        TP: TestPage "NB CN Plus";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.Cst.First(), true);
    end;

    [Test]
    procedure NoHost_PageRunTrap()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.Trap();
        Page.Run(Page::"NB CN Card");
        Check(TP.Cst.First(), true);
    end;

    [Test]
    procedure NoHost_ThenHostTyped()
    var
        TP: TestPage "NB CN Card";
    begin
        Lines();
        TP.OpenEdit();
        TP."No.".SetValue('H9');
        Check(TP.Cst.First(), true);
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
        Check(TP.Cst.First(), true);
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

    [Test]
    procedure NoRow_ListPlus()
    var
        TP: TestPage "NB CN Plus";
    begin
        Lines();
        TP.OpenEdit();
        Check(TP.CCstN.Qty.Editable(), true);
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

    [Test]
    procedure NoRow_NoSrc_Unlinked_EnabledTrue()
    var
        TP: TestPage "NB CN NoSrc";
    begin
        Lines();
        DeleteLines();
        TP.OpenEdit();
        Check(TP.UEn.Qty.Editable(), true);
    end;

    local procedure DeleteLines()
    var
        Line: Record "NB CN Line";
    begin
        Line.DeleteAll();
    end;
}
