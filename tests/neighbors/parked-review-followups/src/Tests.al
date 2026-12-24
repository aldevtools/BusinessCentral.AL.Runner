table 50780 "NHL Line"
{
    fields { field(1; "No."; Code[10]) { } field(2; Head; Code[10]) { } field(3; Quantity; Decimal) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50781 "NHL Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50780 "NHL Lines"
{
    PageType = ListPart;
    SourceTable = "NHL Line";
    layout { area(Content) { repeater(Rows) { field(Quantity; Rec.Quantity) { } field(Note; NoteText) { } } } }
    var NoteText: Text[30];
}

page 50781 "NHL Line Card"
{
    PageType = CardPart;
    SourceTable = "NHL Line";
    layout { area(Content) { field(Quantity; Rec.Quantity) { } field(Note; NoteText) { } } }
    var NoteText: Text[30];
}

page 50782 "NHL Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(View1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(CardView1; "NHL Line Card") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(EnTrue; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = true; }
                part(ConstEdTrue; "NHL Lines") { SubPageLink = Head = const('H1'); Editable = true; }
                part(CardConst; "NHL Line Card") { SubPageLink = Head = const('H1'); }
                part(CardEnTrue; "NHL Line Card") { SubPageLink = Head = field("No."); Enabled = true; }
            }
            group(En)
            {
                Enabled = false;
                part(Const2; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(View2; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(CardView2; "NHL Line Card") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(EdTrue; "NHL Lines") { SubPageLink = Head = field("No."); Editable = true; }
                part(ConstEnTrue; "NHL Lines") { SubPageLink = Head = const('H1'); Enabled = true; }
            }
        }
    }
}

page 50783 "NHL Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(View1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
            }
        }
    }
}

page 50784 "NHL NoSrc"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(Expr1; "NHL Lines") { Editable = Flag; }
                part(CardConst; "NHL Line Card") { SubPageLink = Head = const('H1'); }
                part(ExprLinked; "NHL Lines") { SubPageLink = Head = const('H1'); Editable = Flag; }
                part(Both; "NHL Lines") { Editable = Flag; Enabled = true; }
            }
            group(En)
            {
                Enabled = false;
                part(Const2; "NHL Lines") { SubPageLink = Head = const('H1'); }
            }
        }
    }
    trigger OnOpenPage() begin Flag := true; end;
    var Flag: Boolean;
}

page 50785 "NHL EdF Card"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
            part(CardP; "NHL Line Card") {  }
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
            part(Const; "NHL Lines") { SubPageLink = Head = const('H1'); }
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50786 "NHL EdF Doc"
{
    PageType = Document;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
            part(CardP; "NHL Line Card") {  }
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
            part(Const; "NHL Lines") { SubPageLink = Head = const('H1'); }
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50787 "NHL EdF Plus"
{
    PageType = ListPlus;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
            part(CardP; "NHL Line Card") {  }
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
            part(Const; "NHL Lines") { SubPageLink = Head = const('H1'); }
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50788 "NHL EdF Locked"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
        }
    }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
}

page 50789 "NHL EdF Src"
{
    PageType = Card;
    SourceTable = "NHL Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
        }
    }
}

// Parts a page extension adds: no cell measures them, main's answer stays.
page 50791 "NHL Ext Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout { area(Content) { group(Off) { Editable = false; field(No; Rec."No.") { } } } }
}

pageextension 50792 "NHL Ext Card Parts" extends "NHL Ext Card"
{
    layout { addlast(Off) { part(Added; "NHL Lines") { SubPageLink = Head = const('H1'); } } }
}

page 50793 "NHL EdF Ext"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { group(G) { } } }
}

pageextension 50794 "NHL EdF Ext Parts" extends "NHL EdF Ext"
{
    layout { addlast(Content) { part(Added; "NHL Lines") { } } }
}

// A host locked by CurrPage.Editable(false): no cell has a group over these links there.
page 50795 "NHL Locked Group"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout { area(Content) { group(Off) { Editable = false; part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); } } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
}

// Served beyond the cells: a `where(..)` view on a ListPart, and a false group that is an expression or an outer group.
page 50796 "NHL Forms"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(ViewWhere; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(<> 99)); }
                group(Inner) { Editable = true; part(Nested; "NHL Lines") { SubPageLink = Head = const('H1'); } }
            }
            group(Expr) { Editable = Flag; part(ExprGroup; "NHL Lines") { SubPageLink = Head = const('H1'); } }
        }
    }
    var Flag: Boolean;
}

// Editable ListPlus without a source table, opened for view: the ListPart behind `Editable = true` is measured, the
// CardPart behind it is not.
page 50797 "NHL Ctl Plus"
{
    PageType = ListPlus;
    layout
    {
        area(Content)
        {
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
        }
    }
}

// A read-only host Card over the routes and host calls of issue 11094, and next to them ones no cell has.
page 50798 "NHL Ro Part"
{
    PageType = ListPart;
    SourceTable = "NHL Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Note; NoteText) { } } } }
    var NoteText: Text[30];
}

page 50799 "NHL Ro Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    Editable = false;
    layout { area(Content) { field("No."; Rec."No.") { } part(Lines; "NHL Ro Part") { SubPageLink = Head = field("No."); } } }
    actions { area(Processing) { action(Noop) { trigger OnAction() begin end; } } }
}

page 50800 "NHL Ns Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(UEd; "NHL Line Card") { Editable = true; }
            part(UEn; "NHL Line Card") { Enabled = true; }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CNo; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Enabled = true; }
        }
    }
}

page 50801 "NHL Ns Doc"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            part(UEd; "NHL Line Card") { Editable = true; }
            part(UEn; "NHL Line Card") { Enabled = true; }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CNo; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Enabled = true; }
        }
    }
}

page 50802 "NHL Ns Plus"
{
    PageType = ListPlus;

    layout
    {
        area(Content)
        {
            part(UEd; "NHL Line Card") { Editable = true; }
            part(UEn; "NHL Line Card") { Enabled = true; }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CNo; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Enabled = true; }
        }
    }
}

page 50803 "NHL Flt Card"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(FltCardP; "NHL Line Card") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            part(FltLines; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
        }
    }
}

page 50804 "NHL Route Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(Off)
            {
                Editable = false;
                part(FltLines; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
            }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Editable = true; }
            group(OffSorted)
            {
                Editable = false;
                part(SortedFlt; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No.") where(Quantity = filter(1 .. 10)); }
            }
        }
    }
}

page 50808 "NHL Off Enabled Part"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Lines; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = Flag; }
            }
        }
    }

    var
        Flag: Boolean;
}

page 50809 "NHL Cross Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(G) { Editable = false;
                part(Unlinked; "NHL Lines") { }
                part(ConstCrossed; "NHL Lines") { SubPageLink = Head = const('H1'); Enabled = true; }
                part(ViewEn; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); Enabled = true; }
            }
        }
    }
}

page 50810 "NHL Cross Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(G) { Editable = false;
                part(Expr; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = Flag; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Flag := true;
    end;

    var
        Flag: Boolean;
}

page 50811 "NHL Cross Off Card"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(ConstTrue; "NHL Lines") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CardEn; "NHL Line Card") { Enabled = true; }
        }
    }
}

page 50812 "NHL Cross Off Plus"
{
    PageType = ListPlus;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") { }
        }
    }
}

page 50805 "NHL Group Forms"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(ByExpr)
            {
                Editable = Flag;
                part(Expr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(Expr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(Outer)
            {
                Editable = false;
                group(Inner)
                {
                    Editable = true;
                    part(Nest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(Nest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
            group(EnByExpr)
            {
                Enabled = Flag;
                part(EnExpr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(EnExpr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(EnOuter)
            {
                Enabled = false;
                group(EnInner)
                {
                    Enabled = true;
                    part(EnNest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(EnNest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
        }
    }

    var
        Flag: Boolean;
}

page 50806 "NHL Group Forms Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(ByExpr)
            {
                Editable = Flag;
                part(Expr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(Expr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(Outer)
            {
                Editable = false;
                group(Inner)
                {
                    Editable = true;
                    part(Nest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(Nest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
            group(EnByExpr)
            {
                Enabled = Flag;
                part(EnExpr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(EnExpr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(EnOuter)
            {
                Enabled = false;
                group(EnInner)
                {
                    Enabled = true;
                    part(EnNest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(EnNest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
        }
    }

    var
        Flag: Boolean;
}

page 50807 "NHL Ctl Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

codeunit 50790 "NHL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Init()
    var
        Line: Record "NHL Line";
        Head: Record "NHL Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Quantity := 8;
        Line.Insert();
    end;

    [Test]
    procedure Off_Card_Const1()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const1.Quantity.Editable()) <> 'No' then
            Error('Off_Card_Const1: got %1, want No', Format(TP.Const1.Quantity.Editable()));
    end;

    [Test]
    procedure Off_Card_Const1_Note()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const1.Note.Editable()) <> 'No' then
            Error('Off_Card_Const1_Note: got %1, want No', Format(TP.Const1.Note.Editable()));
    end;

    [Test]
    procedure Off_Card_View1()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.View1.Quantity.Editable()) <> 'No' then
            Error('Off_Card_View1: got %1, want No', Format(TP.View1.Quantity.Editable()));
    end;

    [Test]
    procedure Off_Card_View1_Note()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.View1.Note.Editable()) <> 'No' then
            Error('Off_Card_View1_Note: got %1, want No', Format(TP.View1.Note.Editable()));
    end;

    [Test]
    procedure Off_Card_CardView1()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardView1.Quantity.Editable()) <> 'No' then
            Error('Off_Card_CardView1: got %1, want No', Format(TP.CardView1.Quantity.Editable()));
    end;

    [Test]
    procedure Off_Card_CardView1_Note()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardView1.Note.Editable()) <> 'No' then
            Error('Off_Card_CardView1_Note: got %1, want No', Format(TP.CardView1.Note.Editable()));
    end;

    [Test]
    procedure Off_Card_EnTrue()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnTrue.Quantity.Editable()) <> 'No' then
            Error('Off_Card_EnTrue: got %1, want No', Format(TP.EnTrue.Quantity.Editable()));
    end;

    [Test]
    procedure Off_Card_EnTrue_Note()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnTrue.Note.Editable()) <> 'No' then
            Error('Off_Card_EnTrue_Note: got %1, want No', Format(TP.EnTrue.Note.Editable()));
    end;

    [Test]
    procedure Off_NoSrc_Const1()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const1.Quantity.Editable()) <> 'No' then
            Error('Off_NoSrc_Const1: got %1, want No', Format(TP.Const1.Quantity.Editable()));
    end;

    [Test]
    procedure Off_NoSrc_Const1_Note()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const1.Note.Editable()) <> 'No' then
            Error('Off_NoSrc_Const1_Note: got %1, want No', Format(TP.Const1.Note.Editable()));
    end;

    [Test]
    procedure Off_NoSrc_Expr1()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Expr1.Quantity.Editable()) <> 'No' then
            Error('Off_NoSrc_Expr1: got %1, want No', Format(TP.Expr1.Quantity.Editable()));
    end;

    [Test]
    procedure Off_NoSrc_Expr1_Note()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Expr1.Note.Editable()) <> 'No' then
            Error('Off_NoSrc_Expr1_Note: got %1, want No', Format(TP.Expr1.Note.Editable()));
    end;

    [Test]
    procedure En_Const2()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const2.Quantity.Enabled()) <> 'No' then
            Error('En_Const2: got %1, want No', Format(TP.Const2.Quantity.Enabled()));
    end;

    [Test]
    procedure En_View2()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.View2.Quantity.Enabled()) <> 'No' then
            Error('En_View2: got %1, want No', Format(TP.View2.Quantity.Enabled()));
    end;

    [Test]
    procedure En_CardView2()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardView2.Quantity.Enabled()) <> 'No' then
            Error('En_CardView2: got %1, want No', Format(TP.CardView2.Quantity.Enabled()));
    end;

    [Test]
    procedure En_EdTrue()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EdTrue.Quantity.Enabled()) <> 'No' then
            Error('En_EdTrue: got %1, want No', Format(TP.EdTrue.Quantity.Enabled()));
    end;

    [Test]
    procedure EdF_Card_Lines_OpenEdit()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Lines.Note.Editable()) <> 'No' then
            Error('EdF_Card_Lines_OpenEdit: got %1, want No', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure EdF_Card_Lines_OpenView()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.Lines.Note.Editable()) <> 'No' then
            Error('EdF_Card_Lines_OpenView: got %1, want No', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure EdF_Card_CardP_OpenEdit()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardP.Note.Editable()) <> 'No' then
            Error('EdF_Card_CardP_OpenEdit: got %1, want No', Format(TP.CardP.Note.Editable()));
    end;

    [Test]
    procedure EdF_Card_CardP_OpenView()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CardP.Note.Editable()) <> 'No' then
            Error('EdF_Card_CardP_OpenView: got %1, want No', Format(TP.CardP.Note.Editable()));
    end;

    [Test]
    procedure EdF_Card_LinesTrue_OpenEdit()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.LinesTrue.Note.Editable()) <> 'No' then
            Error('EdF_Card_LinesTrue_OpenEdit: got %1, want No', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure EdF_Card_LinesTrue_OpenView()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesTrue.Note.Editable()) <> 'No' then
            Error('EdF_Card_LinesTrue_OpenView: got %1, want No', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure EdF_Doc_Lines_OpenEdit()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Lines.Note.Editable()) <> 'No' then
            Error('EdF_Doc_Lines_OpenEdit: got %1, want No', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure EdF_Doc_Lines_OpenView()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.Lines.Note.Editable()) <> 'No' then
            Error('EdF_Doc_Lines_OpenView: got %1, want No', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure EdF_Doc_CardP_OpenEdit()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardP.Note.Editable()) <> 'No' then
            Error('EdF_Doc_CardP_OpenEdit: got %1, want No', Format(TP.CardP.Note.Editable()));
    end;

    [Test]
    procedure EdF_Doc_CardP_OpenView()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CardP.Note.Editable()) <> 'No' then
            Error('EdF_Doc_CardP_OpenView: got %1, want No', Format(TP.CardP.Note.Editable()));
    end;

    [Test]
    procedure EdF_Doc_LinesTrue_OpenEdit()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.LinesTrue.Note.Editable()) <> 'No' then
            Error('EdF_Doc_LinesTrue_OpenEdit: got %1, want No', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure EdF_Doc_LinesTrue_OpenView()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesTrue.Note.Editable()) <> 'No' then
            Error('EdF_Doc_LinesTrue_OpenView: got %1, want No', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure EdF_Plus_Lines_OpenEdit()
    var
        TP: TestPage "NHL EdF Plus";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Lines.Note.Editable()) <> 'No' then
            Error('EdF_Plus_Lines_OpenEdit: got %1, want No', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure EdF_Plus_Lines_OpenView()
    var
        TP: TestPage "NHL EdF Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.Lines.Note.Editable()) <> 'No' then
            Error('EdF_Plus_Lines_OpenView: got %1, want No', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure EdF_Plus_CardP_OpenEdit()
    var
        TP: TestPage "NHL EdF Plus";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardP.Note.Editable()) <> 'No' then
            Error('EdF_Plus_CardP_OpenEdit: got %1, want No', Format(TP.CardP.Note.Editable()));
    end;

    [Test]
    procedure EdF_Plus_CardP_OpenView()
    var
        TP: TestPage "NHL EdF Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CardP.Note.Editable()) <> 'No' then
            Error('EdF_Plus_CardP_OpenView: got %1, want No', Format(TP.CardP.Note.Editable()));
    end;

    [Test]
    procedure EdF_Plus_LinesTrue_OpenEdit()
    var
        TP: TestPage "NHL EdF Plus";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.LinesTrue.Note.Editable()) <> 'No' then
            Error('EdF_Plus_LinesTrue_OpenEdit: got %1, want No', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure EdF_Plus_LinesTrue_OpenView()
    var
        TP: TestPage "NHL EdF Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesTrue.Note.Editable()) <> 'No' then
            Error('EdF_Plus_LinesTrue_OpenView: got %1, want No', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure Served_Off_ConstEdTrue()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.ConstEdTrue.Note.Editable()) <> 'No' then
            Error('Served_Off_ConstEdTrue: got %1, want No', Format(TP.ConstEdTrue.Note.Editable()));
    end;

    [Test]
    procedure Served_Off_CardConst()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardConst.Note.Editable()) <> 'No' then
            Error('Served_Off_CardConst: got %1, want No', Format(TP.CardConst.Note.Editable()));
    end;

    [Test]
    procedure Keep_Off_CardEnTrue()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardEnTrue.Note.Editable()) <> 'No' then
            Error('Keep_Off_CardEnTrue: got %1, want No', Format(TP.CardEnTrue.Note.Editable()));
    end;

    [Test]
    procedure Served_En_ConstEnTrue()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.ConstEnTrue.Quantity.Enabled()) <> 'No' then
            Error('Served_En_ConstEnTrue: got %1, want No', Format(TP.ConstEnTrue.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Const1()
    var
        TP: TestPage "NHL Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const1.Note.Editable()) <> 'No' then
            Error('Served_Doc_Const1: got %1, want No', Format(TP.Const1.Note.Editable()));
    end;

    [Test]
    procedure Served_Doc_View1()
    var
        TP: TestPage "NHL Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.View1.Note.Editable()) <> 'No' then
            Error('Served_Doc_View1: got %1, want No', Format(TP.View1.Note.Editable()));
    end;

    [Test]
    procedure Served_NoSrc_CardConst()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardConst.Note.Editable()) <> 'No' then
            Error('Served_NoSrc_CardConst: got %1, want No', Format(TP.CardConst.Note.Editable()));
    end;

    [Test]
    procedure Keep_NoSrc_ExprLinked()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.ExprLinked.Note.Editable()) <> 'No' then
            Error('Keep_NoSrc_ExprLinked: got %1, want No', Format(TP.ExprLinked.Note.Editable()));
    end;

    [Test]
    procedure Keep_NoSrc_Both()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Both.Note.Editable()) <> 'Yes' then
            Error('Keep_NoSrc_Both: got %1, want Yes', Format(TP.Both.Note.Editable()));
    end;

    [Test]
    procedure Served_NoSrc_Enabled()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const2.Quantity.Enabled()) <> 'No' then
            Error('Served_NoSrc_Enabled: got %1, want No', Format(TP.Const2.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_EdF_CardTrue()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CardTrue.Note.Editable()) <> 'No' then
            Error('Served_EdF_CardTrue: got %1, want No', Format(TP.CardTrue.Note.Editable()));
    end;

    [Test]
    procedure Served_EdF_Const()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const.Note.Editable()) <> 'No' then
            Error('Served_EdF_Const: got %1, want No', Format(TP.Const.Note.Editable()));
    end;

    [Test]
    procedure Served_EdF_LinesEn()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.LinesEn.Note.Editable()) <> 'No' then
            Error('Served_EdF_LinesEn: got %1, want No', Format(TP.LinesEn.Note.Editable()));
    end;

    [Test]
    procedure Keep_EdF_Locked()
    var
        TP: TestPage "NHL EdF Locked";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Lines.Note.Editable()) <> 'Yes' then
            Error('Keep_EdF_Locked: got %1, want Yes', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure Keep_EdF_SourceTable()
    var
        TP: TestPage "NHL EdF Src";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Lines.Note.Editable()) <> 'Yes' then
            Error('Keep_EdF_SourceTable: got %1, want Yes', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure Keep_Off_ExtensionPart()
    var
        TP: TestPage "NHL Ext Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Added.Note.Editable()) <> 'Yes' then
            Error('Keep_Off_ExtensionPart: got %1, want Yes', Format(TP.Added.Note.Editable()));
    end;

    [Test]
    procedure Served_EdF_ExtensionPart()
    var
        TP: TestPage "NHL EdF Ext";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Added.Note.Editable()) <> 'No' then
            Error('Served_EdF_ExtensionPart: got %1, want No', Format(TP.Added.Note.Editable()));
    end;

    [Test]
    procedure Served_View_EdF_ExtensionPart()
    var
        TP: TestPage "NHL EdF Ext";
    begin
        Init();
        TP.OpenView();
        if Format(TP.Added.Note.Editable()) <> 'No' then
            Error('Served_View_EdF_ExtensionPart: got %1, want No', Format(TP.Added.Note.Editable()));
    end;

    // OpenNew, Page.Run and a locked host: no cell opens a const or SubPageView part under a false group that way.
    [Test]
    procedure Served_Off_OpenNewConst()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenNew();
        if Format(TP.Const1.Note.Editable()) <> 'No' then
            Error('Served_Off_OpenNewConst: got %1, want No', Format(TP.Const1.Note.Editable()));
    end;

    [Test]
    procedure Served_Off_PageRunConst()
    var
        Card: Page "NHL Card";
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.Trap();
        Card.Run();
        if Format(TP.Const1.Note.Editable()) <> 'No' then
            Error('Served_Off_PageRunConst: got %1, want No', Format(TP.Const1.Note.Editable()));
    end;

    [Test]
    procedure Keep_Off_LockedConst()
    var
        TP: TestPage "NHL Locked Group";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Const1.Note.Editable()) <> 'Yes' then
            Error('Keep_Off_LockedConst: got %1, want Yes', Format(TP.Const1.Note.Editable()));
    end;

    [Test]
    procedure Off_Forms_ViewWhere()
    var
        TP: TestPage "NHL Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.ViewWhere.Note.Editable()) <> 'No' then
            Error('Off_Forms_ViewWhere: got %1, want No', Format(TP.ViewWhere.Note.Editable()));
    end;

    [Test]
    procedure Off_Forms_Nested()
    var
        TP: TestPage "NHL Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Nested.Note.Editable()) <> 'No' then
            Error('Off_Forms_Nested: got %1, want No', Format(TP.Nested.Note.Editable()));
    end;

    [Test]
    procedure Off_Forms_ExprGroup()
    var
        TP: TestPage "NHL Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.ExprGroup.Note.Editable()) <> 'No' then
            Error('Off_Forms_ExprGroup: got %1, want No', Format(TP.ExprGroup.Note.Editable()));
    end;

    [Test]
    procedure View_Plus_LinesTrue()
    var
        TP: TestPage "NHL Ctl Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesTrue.Note.Editable()) <> 'Yes' then
            Error('View_Plus_LinesTrue: got %1, want Yes', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure Served_View_Plus_CardTrue()
    var
        TP: TestPage "NHL Ctl Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CardTrue.Note.Editable()) <> 'Yes' then
            Error('Served_View_Plus_CardTrue: got %1, want Yes', Format(TP.CardTrue.Note.Editable()));
        if Format(TP.CardTrue.Quantity.Editable()) <> 'Yes' then
            Error('Served_View_Plus_CardTrue: Quantity got %1, want Yes', Format(TP.CardTrue.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Ro_ViewAction()
    var
        TP: TestPage "NHL Ro Card";
        Card: Page "NHL Ro Card";
        Head: Record "NHL Head";
    begin
        Init();
        HandlerRead := '';
        TP.OpenEdit();
        TP.View().Invoke();
        HandlerRead := Format(TP.Lines.Note.Editable());
        if HandlerRead <> 'No' then
            Error('Served_Ro_ViewAction: got %1, want No', HandlerRead);
    end;

    [Test]
    [HandlerFunctions('RoHandler')]
    procedure Served_Ro_PageHandler()
    var
        TP: TestPage "NHL Ro Card";
        Card: Page "NHL Ro Card";
        Head: Record "NHL Head";
    begin
        Init();
        HandlerRead := '';
        Page.Run(Page::"NHL Ro Card");
        if HandlerRead <> 'No' then
            Error('Served_Ro_PageHandler: got %1, want No', HandlerRead);
    end;

    [Test]
    procedure Served_Ro_GoToKey()
    var
        TP: TestPage "NHL Ro Card";
        Card: Page "NHL Ro Card";
        Head: Record "NHL Head";
    begin
        Init();
        HandlerRead := '';
        TP.OpenEdit();
        TP.GoToKey('H1');
        HandlerRead := Format(TP.Lines.Note.Editable());
        if HandlerRead <> 'No' then
            Error('Served_Ro_GoToKey: got %1, want No', HandlerRead);
    end;

    [Test]
    procedure Keep_Ro_Previous()
    var
        TP: TestPage "NHL Ro Card";
        Card: Page "NHL Ro Card";
        Head: Record "NHL Head";
    begin
        Init();
        HandlerRead := '';
        TP.OpenEdit();
        TP.Previous();
        HandlerRead := Format(TP.Lines.Note.Editable());
        if HandlerRead <> 'Yes' then
            Error('Keep_Ro_Previous: got %1, want Yes', HandlerRead);
    end;

    [Test]
    procedure Keep_Ro_Last()
    var
        TP: TestPage "NHL Ro Card";
        Card: Page "NHL Ro Card";
        Head: Record "NHL Head";
    begin
        Init();
        HandlerRead := '';
        TP.OpenEdit();
        TP.Last();
        HandlerRead := Format(TP.Lines.Note.Editable());
        if HandlerRead <> 'Yes' then
            Error('Keep_Ro_Last: got %1, want Yes', HandlerRead);
    end;

    [Test]
    [HandlerFunctions('RoHandler')]
    procedure Keep_Ro_SetRecordHandler()
    var
        TP: TestPage "NHL Ro Card";
        Card: Page "NHL Ro Card";
        Head: Record "NHL Head";
    begin
        Init();
        HandlerRead := '';
        Head.Get('H1');
        Card.SetRecord(Head);
        Card.Run();
        if HandlerRead <> 'Yes' then
            Error('Keep_Ro_SetRecordHandler: got %1, want Yes', HandlerRead);
    end;

    [Test]
    procedure Keep_Ro_ActionAfterView()
    var
        TP: TestPage "NHL Ro Card";
    begin
        Init();
        TP.OpenEdit();
        TP.View().Invoke();
        TP.Noop.Invoke();
        if Format(TP.Lines.Note.Editable()) <> 'Yes' then
            Error('Keep_Ro_ActionAfterView: got %1, want Yes', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure Keep_Ro_ActionBeforeView()
    var
        TP: TestPage "NHL Ro Card";
    begin
        Init();
        TP.OpenEdit();
        TP.Noop.Invoke();
        TP.View().Invoke();
        if Format(TP.Lines.Note.Editable()) <> 'Yes' then
            Error('Keep_Ro_ActionBeforeView: got %1, want Yes', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure Served_NsCard_UEd_View()
    var
        TP: TestPage "NHL Ns Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.UEd.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsCard_UEd_View: got %1, want Yes', Format(TP.UEd.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsCard_UEn_View()
    var
        TP: TestPage "NHL Ns Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.UEn.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsCard_UEn_View: got %1, want Yes', Format(TP.UEn.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsCard_CEd_View()
    var
        TP: TestPage "NHL Ns Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CEd.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsCard_CEd_View: got %1, want Yes', Format(TP.CEd.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsCard_CNo_Edit()
    var
        TP: TestPage "NHL Ns Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CNo.Quantity.Editable()) <> 'No' then
            Error('Served_NsCard_CNo_Edit: got %1, want No', Format(TP.CNo.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsCard_CNo_View()
    var
        TP: TestPage "NHL Ns Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CNo.Quantity.Editable()) <> 'No' then
            Error('Served_NsCard_CNo_View: got %1, want No', Format(TP.CNo.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsDoc_UEd_View()
    var
        TP: TestPage "NHL Ns Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.UEd.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsDoc_UEd_View: got %1, want Yes', Format(TP.UEd.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsDoc_UEn_View()
    var
        TP: TestPage "NHL Ns Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.UEn.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsDoc_UEn_View: got %1, want Yes', Format(TP.UEn.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsDoc_CEd_View()
    var
        TP: TestPage "NHL Ns Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CEd.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsDoc_CEd_View: got %1, want Yes', Format(TP.CEd.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsDoc_CNo_Edit()
    var
        TP: TestPage "NHL Ns Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CNo.Quantity.Editable()) <> 'No' then
            Error('Served_NsDoc_CNo_Edit: got %1, want No', Format(TP.CNo.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsDoc_CNo_View()
    var
        TP: TestPage "NHL Ns Doc";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CNo.Quantity.Editable()) <> 'No' then
            Error('Served_NsDoc_CNo_View: got %1, want No', Format(TP.CNo.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsPlus_UEd_View()
    var
        TP: TestPage "NHL Ns Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.UEd.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsPlus_UEd_View: got %1, want Yes', Format(TP.UEd.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsPlus_UEn_View()
    var
        TP: TestPage "NHL Ns Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.UEn.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsPlus_UEn_View: got %1, want Yes', Format(TP.UEn.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsPlus_CEd_View()
    var
        TP: TestPage "NHL Ns Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CEd.Quantity.Editable()) <> 'Yes' then
            Error('Served_NsPlus_CEd_View: got %1, want Yes', Format(TP.CEd.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsPlus_CNo_Edit()
    var
        TP: TestPage "NHL Ns Plus";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.CNo.Quantity.Editable()) <> 'No' then
            Error('Served_NsPlus_CNo_Edit: got %1, want No', Format(TP.CNo.Quantity.Editable()));
    end;

    [Test]
    procedure Served_NsPlus_CNo_View()
    var
        TP: TestPage "NHL Ns Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.CNo.Quantity.Editable()) <> 'No' then
            Error('Served_NsPlus_CNo_View: got %1, want No', Format(TP.CNo.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Flt_CardNoRow_Edit()
    var
        TP: TestPage "NHL Flt Card";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.FltCardP.Quantity.Editable()) <> 'No' then
            Error('Served_Flt_CardNoRow_Edit: got %1, want No', Format(TP.FltCardP.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Flt_Lines_View()
    var
        TP: TestPage "NHL Flt Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.FltLines.Quantity.Editable()) <> 'No' then
            Error('Served_Flt_Lines_View: got %1, want No', Format(TP.FltLines.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_Doc_New_ConstEdTrue()
    var
        TP: TestPage "NHL Route Doc";
    begin
        Init();
        TP.OpenNew();
        if Format(TP.CEd.Quantity.Editable()) <> 'Yes' then
            Error('Keep_Doc_New_ConstEdTrue: got %1, want Yes', Format(TP.CEd.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_Doc_New_FilterGroup()
    var
        TP: TestPage "NHL Route Doc";
    begin
        Init();
        TP.OpenNew();
        if Format(TP.FltLines.Quantity.Editable()) <> 'Yes' then
            Error('Keep_Doc_New_FilterGroup: got %1, want Yes', Format(TP.FltLines.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Ro_ViewManyReads()
    var
        TP: TestPage "NHL Ro Card";
        I: Integer;
    begin
        Init();
        TP.OpenEdit();
        TP.View().Invoke();
        for I := 1 to 40 do
            if TP.Lines.Note.Editable() then
                Error('Served_Ro_ViewManyReads: Yes on read %1', I);
    end;

    [Test]
    procedure Keep_Doc_SortedFilterGroup()
    var
        TP: TestPage "NHL Route Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.SortedFlt.Quantity.Editable()) <> 'Yes' then
            Error('Keep_Doc_SortedFilterGroup: got %1, want Yes', Format(TP.SortedFlt.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_Doc_NewCall_ConstEdTrue()
    var
        TP: TestPage "NHL Route Doc";
    begin
        Init();
        TP.OpenEdit();
        TP.New();
        if Format(TP.CEd.Quantity.Editable()) <> 'Yes' then
            Error('Keep_Doc_NewCall_ConstEdTrue: got %1, want Yes', Format(TP.CEd.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_Doc_NewCall_FilterGroup()
    var
        TP: TestPage "NHL Route Doc";
    begin
        Init();
        TP.OpenEdit();
        TP.New();
        if Format(TP.FltLines.Quantity.Editable()) <> 'Yes' then
            Error('Keep_Doc_NewCall_FilterGroup: got %1, want Yes', Format(TP.FltLines.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_View_Plus_CardTrue_NoRow()
    var
        TP: TestPage "NHL Ctl Plus";
        Line: Record "NHL Line";
    begin
        Init();
        Line.DeleteAll();
        TP.OpenView();
        if Format(TP.CardTrue.Note.Editable()) <> 'Yes' then
            Error('Keep_View_Plus_CardTrue_NoRow: Note got %1, want Yes', Format(TP.CardTrue.Note.Editable()));
        if Format(TP.CardTrue.Quantity.Editable()) <> 'No' then
            Error('Keep_View_Plus_CardTrue_NoRow: Quantity got %1, want No', Format(TP.CardTrue.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_Ro_ViewEditView()
    var
        TP: TestPage "NHL Ro Card";
    begin
        Init();
        TP.OpenEdit();
        TP.View().Invoke();
        TP.Edit().Invoke();
        TP.View().Invoke();
        if Format(TP.Lines.Note.Editable()) <> 'Yes' then
            Error('Keep_Ro_ViewEditView: got %1, want Yes', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure Keep_Ro_EditBeforeView()
    var
        TP: TestPage "NHL Ro Card";
    begin
        Init();
        TP.OpenEdit();
        TP.Edit().Invoke();
        TP.View().Invoke();
        if Format(TP.Lines.Note.Editable()) <> 'Yes' then
            Error('Keep_Ro_EditBeforeView: got %1, want Yes', Format(TP.Lines.Note.Editable()));
    end;

    [Test]
    procedure Served_Ro_ViewManyHostReads()
    var
        TP: TestPage "NHL Ro Card";
        I: Integer;
        Read: Text;
    begin
        Init();
        TP.OpenEdit();
        TP.View().Invoke();
        for I := 1 to 300 do
            Read := TP."No.".Value();
        if TP.Lines.Note.Editable() then
            Error('Served_Ro_ViewManyHostReads: Yes after %1', Read);
    end;

    [Test]
    procedure Served_Forms_Filter_Expr1()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Expr1.Quantity.Editable()) <> 'No' then
            Error('Served_Forms_Filter_Expr1: got %1, want No', Format(TP.Expr1.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Forms_Filter_Expr0()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Expr0.Quantity.Editable()) <> 'No' then
            Error('Served_Forms_Filter_Expr0: got %1, want No', Format(TP.Expr0.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Forms_Filter_Nest1()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Nest1.Quantity.Editable()) <> 'No' then
            Error('Served_Forms_Filter_Nest1: got %1, want No', Format(TP.Nest1.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Forms_Filter_Nest0()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Nest0.Quantity.Editable()) <> 'No' then
            Error('Served_Forms_Filter_Nest0: got %1, want No', Format(TP.Nest0.Quantity.Editable()));
    end;

    [Test]
    procedure Served_Card_Prop_EnExpr1()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnExpr1.Quantity.Editable()) <> 'Yes' then
            Error('Served_Card_Prop_EnExpr1: EnExpr1.Quantity.Editable() got %1, want Yes', Format(TP.EnExpr1.Quantity.Editable()));
        if Format(TP.EnExpr1.Quantity.Enabled()) <> 'No' then
            Error('Served_Card_Prop_EnExpr1: EnExpr1.Quantity.Enabled() got %1, want No', Format(TP.EnExpr1.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Card_Prop_EnExpr0()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnExpr0.Quantity.Editable()) <> 'Yes' then
            Error('Served_Card_Prop_EnExpr0: EnExpr0.Quantity.Editable() got %1, want Yes', Format(TP.EnExpr0.Quantity.Editable()));
        if Format(TP.EnExpr0.Quantity.Enabled()) <> 'No' then
            Error('Served_Card_Prop_EnExpr0: EnExpr0.Quantity.Enabled() got %1, want No', Format(TP.EnExpr0.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Card_Prop_EnNest1()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnNest1.Quantity.Editable()) <> 'Yes' then
            Error('Served_Card_Prop_EnNest1: EnNest1.Quantity.Editable() got %1, want Yes', Format(TP.EnNest1.Quantity.Editable()));
        if Format(TP.EnNest1.Quantity.Enabled()) <> 'No' then
            Error('Served_Card_Prop_EnNest1: EnNest1.Quantity.Enabled() got %1, want No', Format(TP.EnNest1.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Card_Prop_EnNest0()
    var
        TP: TestPage "NHL Group Forms";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnNest0.Quantity.Editable()) <> 'Yes' then
            Error('Served_Card_Prop_EnNest0: EnNest0.Quantity.Editable() got %1, want Yes', Format(TP.EnNest0.Quantity.Editable()));
        if Format(TP.EnNest0.Quantity.Enabled()) <> 'No' then
            Error('Served_Card_Prop_EnNest0: EnNest0.Quantity.Enabled() got %1, want No', Format(TP.EnNest0.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_Expr1()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Expr1.Quantity.Editable()) <> 'No' then
            Error('Served_Doc_Prop_Expr1: Expr1.Quantity.Editable() got %1, want No', Format(TP.Expr1.Quantity.Editable()));
        if Format(TP.Expr1.Quantity.Enabled()) <> 'Yes' then
            Error('Served_Doc_Prop_Expr1: Expr1.Quantity.Enabled() got %1, want Yes', Format(TP.Expr1.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_Expr0()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Expr0.Quantity.Editable()) <> 'No' then
            Error('Served_Doc_Prop_Expr0: Expr0.Quantity.Editable() got %1, want No', Format(TP.Expr0.Quantity.Editable()));
        if Format(TP.Expr0.Quantity.Enabled()) <> 'Yes' then
            Error('Served_Doc_Prop_Expr0: Expr0.Quantity.Enabled() got %1, want Yes', Format(TP.Expr0.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_Nest1()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Nest1.Quantity.Editable()) <> 'No' then
            Error('Served_Doc_Prop_Nest1: Nest1.Quantity.Editable() got %1, want No', Format(TP.Nest1.Quantity.Editable()));
        if Format(TP.Nest1.Quantity.Enabled()) <> 'Yes' then
            Error('Served_Doc_Prop_Nest1: Nest1.Quantity.Enabled() got %1, want Yes', Format(TP.Nest1.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_Nest0()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.Nest0.Quantity.Editable()) <> 'No' then
            Error('Served_Doc_Prop_Nest0: Nest0.Quantity.Editable() got %1, want No', Format(TP.Nest0.Quantity.Editable()));
        if Format(TP.Nest0.Quantity.Enabled()) <> 'Yes' then
            Error('Served_Doc_Prop_Nest0: Nest0.Quantity.Enabled() got %1, want Yes', Format(TP.Nest0.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_EnExpr1()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnExpr1.Quantity.Editable()) <> 'Yes' then
            Error('Served_Doc_Prop_EnExpr1: EnExpr1.Quantity.Editable() got %1, want Yes', Format(TP.EnExpr1.Quantity.Editable()));
        if Format(TP.EnExpr1.Quantity.Enabled()) <> 'No' then
            Error('Served_Doc_Prop_EnExpr1: EnExpr1.Quantity.Enabled() got %1, want No', Format(TP.EnExpr1.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_EnExpr0()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnExpr0.Quantity.Editable()) <> 'Yes' then
            Error('Served_Doc_Prop_EnExpr0: EnExpr0.Quantity.Editable() got %1, want Yes', Format(TP.EnExpr0.Quantity.Editable()));
        if Format(TP.EnExpr0.Quantity.Enabled()) <> 'No' then
            Error('Served_Doc_Prop_EnExpr0: EnExpr0.Quantity.Enabled() got %1, want No', Format(TP.EnExpr0.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_EnNest1()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnNest1.Quantity.Editable()) <> 'Yes' then
            Error('Served_Doc_Prop_EnNest1: EnNest1.Quantity.Editable() got %1, want Yes', Format(TP.EnNest1.Quantity.Editable()));
        if Format(TP.EnNest1.Quantity.Enabled()) <> 'No' then
            Error('Served_Doc_Prop_EnNest1: EnNest1.Quantity.Enabled() got %1, want No', Format(TP.EnNest1.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_Doc_Prop_EnNest0()
    var
        TP: TestPage "NHL Group Forms Doc";
    begin
        Init();
        TP.OpenEdit();
        if Format(TP.EnNest0.Quantity.Editable()) <> 'Yes' then
            Error('Served_Doc_Prop_EnNest0: EnNest0.Quantity.Editable() got %1, want Yes', Format(TP.EnNest0.Quantity.Editable()));
        if Format(TP.EnNest0.Quantity.Enabled()) <> 'No' then
            Error('Served_Doc_Prop_EnNest0: EnNest0.Quantity.Enabled() got %1, want No', Format(TP.EnNest0.Quantity.Enabled()));
    end;

    [Test]
    procedure Served_View_Plus_LinesTrue_Record()
    var
        TP: TestPage "NHL Ctl Plus";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesTrue.Quantity.Editable()) <> 'Yes' then
            Error('Served_View_Plus_LinesTrue_Record: LinesTrue.Quantity.Editable() got %1, want Yes', Format(TP.LinesTrue.Quantity.Editable()));
        if Format(TP.LinesTrue.Note.Editable()) <> 'Yes' then
            Error('Served_View_Plus_LinesTrue_Record: LinesTrue.Note.Editable() got %1, want Yes', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure Keep_View_Plus_LinesTrue_NoRow()
    var
        TP: TestPage "NHL Ctl Plus";
        Line: Record "NHL Line";
    begin
        Init();
        Line.DeleteAll();
        TP.OpenView();
        if Format(TP.LinesTrue.Note.Editable()) <> 'Yes' then
            Error('Keep_View_Plus_LinesTrue_NoRow: LinesTrue.Note.Editable() got %1, want Yes', Format(TP.LinesTrue.Note.Editable()));
    end;

    [Test]
    procedure Keep_View_Card_LinesEn_Note()
    var
        TP: TestPage "NHL Ctl Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesEn.Note.Editable()) <> 'Yes' then
            Error('Keep_View_Card_LinesEn_Note: LinesEn.Note.Editable() got %1, want Yes', Format(TP.LinesEn.Note.Editable()));
    end;

    [Test]
    procedure Served_View_Card_LinesEn_Record()
    var
        TP: TestPage "NHL Ctl Card";
    begin
        Init();
        TP.OpenView();
        if Format(TP.LinesEn.Quantity.Editable()) <> 'Yes' then
            Error('Served_View_Card_LinesEn_Record: LinesEn.Quantity.Editable() got %1, want Yes', Format(TP.LinesEn.Quantity.Editable()));
    end;

    [Test]
    procedure Keep_EdF_Doc_Record_OpenEdit()
    var
        TP: TestPage "NHL EdF Doc";
    begin
        Init();
        TP.OpenEdit();
        if TP.Lines.Quantity.Editable() then
            Error('Keep_EdF_Doc_Record_OpenEdit: got Yes, want No');
    end;

    [Test]
    procedure Keep_EdF_Card_CardRecord_OpenView()
    var
        TP: TestPage "NHL EdF Card";
    begin
        Init();
        TP.OpenView();
        if TP.CardP.Quantity.Editable() then
            Error('Keep_EdF_Card_CardRecord_OpenView: got Yes, want No');
    end;

    [Test]
    procedure Keep_View_Card_ConstOff_Record()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenView();
        if TP.Const1.Quantity.Editable() then
            Error('Keep_View_Card_ConstOff_Record: got Yes, want No');
    end;

    [Test]
    procedure Keep_View_OffGroup_FalseEnabledPart()
    var
        TP: TestPage "NHL Off Enabled Part";
    begin
        Init();
        TP.OpenView();
        if TP.Lines.Quantity.Editable() then
            Error('Keep_View_OffGroup_FalseEnabledPart: got Yes, want No');
    end;

    [Test]
    procedure Keep_Cross_Unlinked()
    var
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.Unlinked.Quantity.Editable() then
            Error('Keep_Cross_Unlinked: Yes');
    end;

    [Test]
    procedure Keep_Cross_ConstCrossed()
    var
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.ConstCrossed.Quantity.Editable() then
            Error('Keep_Cross_ConstCrossed: Yes');
    end;

    [Test]
    procedure Keep_Cross_ViewEnTrue()
    var
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.ViewEn.Quantity.Editable() then
            Error('Keep_Cross_ViewEnTrue: Yes');
    end;

    [Test]
    procedure Keep_Cross_DocExpr()
    var
        TP: TestPage "NHL Cross Doc";
    begin
        Init();
        TP.OpenEdit();
        if TP.Expr.Quantity.Editable() then
            Error('Keep_Cross_DocExpr: Yes');
    end;

    [Test]
    procedure Keep_Cross_OffConstTrue()
    var
        TP: TestPage "NHL Cross Off Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.ConstTrue.Quantity.Editable() then
            Error('Keep_Cross_OffConstTrue: Yes');
    end;

    [Test]
    procedure Keep_Cross_OffCardEn()
    var
        TP: TestPage "NHL Cross Off Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.CardEn.Quantity.Editable() then
            Error('Keep_Cross_OffCardEn: Yes');
    end;

    [Test]
    procedure Keep_Cross_OffPlusNoRow()
    var
        TP: TestPage "NHL Cross Off Plus";
        Line: Record "NHL Line";
    begin
        Init();
        Line.DeleteAll();
        TP.OpenEdit();
        if TP.Lines.Quantity.Editable() then
            Error('Keep_Cross_OffPlusNoRow: Yes');
    end;

    [PageHandler]
    procedure RoHandler(var TP: TestPage "NHL Ro Card")
    begin
        HandlerRead := Format(TP.Lines.Note.Editable());
    end;

    var
        HandlerRead: Text;
}
