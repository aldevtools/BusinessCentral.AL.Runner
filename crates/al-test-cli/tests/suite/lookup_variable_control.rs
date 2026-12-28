//! `TestField.Lookup()` on a page variable control with its own TableRelation (`relation_lookup_variable.rs`, assumption
//! lookup-variable-control): the served shape, and one shape per refusal of its gate. The measured behavior itself is the
//! corpus's (corpus PR 2881, LookupRelationVariable.al).

const SRC: &str = r#"
table 69860 "LV Shade" { LookupPageId = "LV Shades"; fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; "Code") { } } }
table 69861 "LV Find" { LookupPageId = "LV Finds"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
table 69862 "LV Fix" { LookupPageId = "LV Fixes"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
page 69860 "LV Shades"
{
    PageType = List; SourceTable = "LV Shade";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    actions { area(Processing) { action(Noop) { trigger OnAction() begin end; } } }
}
page 69861 "LV Finds"
{
    PageType = List; SourceTable = "LV Find";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
}
page 69862 "LV Fixes"
{
    PageType = List; SourceTable = "LV Fix"; ModifyAllowed = false;
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin end;
}
page 69863 "LV Card"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(Plain; Plain) { TableRelation = "LV Shade"."Code"; }
            field(ByName; Plain) { TableRelation = "LV Shade".Name; }
            field(Filtered; Plain) { TableRelation = "LV Shade"."Code" where(Name = const('Sky')); }
            field(Number; Number) { TableRelation = "LV Shade"."Code"; }
            field(Short; Short) { TableRelation = "LV Shade"."Code"; }
            field(Find; Plain) { TableRelation = "LV Find"; }
            field(Fix; Plain) { TableRelation = "LV Fix"; }
            field(Fails; Plain)
            {
                TableRelation = "LV Shade"."Code";
                trigger OnAfterLookup(Selected: RecordRef) begin Error('after'); end;
            }
        }
    }
    var Plain: Code[10]; Short: Code[3]; Number: Integer;
}
page 69867 "LV Locked"
{
    PageType = Card; Editable = false;
    layout { area(Content) { field(Plain; Plain) { TableRelation = "LV Shade"."Code"; } } }
    var Plain: Code[10];
}
page 69868 "LV Dialog"
{
    PageType = StandardDialog;
    layout
    {
        area(Content)
        {
            group(G) { Caption = 'G'; field(Plain; Plain) { TableRelation = "LV Shade"."Code"; } }
            group(Shut) { Editable = false; field(Shut_; Plain) { TableRelation = "LV Shade"."Code"; } }
            field(Open_; Plain) { TableRelation = "LV Shade"."Code"; Editable = true; }
            field(Held; Held) { TableRelation = "LV Shade"."Code"; }
        }
    }
    trigger OnOpenPage() begin Held := 'RED'; end;
    var Plain: Code[10]; Held: Text[10];
}
page 69864 "LV Plus"
{
    PageType = ListPlus;
    layout { area(Content) { field(Plain; Plain) { TableRelation = "LV Shade"."Code"; } } }
    var Plain: Code[10];
}
page 69865 "LV Repeated"
{
    PageType = Worksheet; SourceTable = "LV Shade";
    layout { area(Content) { repeater(R) { field(Plain; Plain) { TableRelation = "LV Shade"."Code"; } } } }
    var Plain: Code[10];
}
page 69869 "LV Modes"
{
    PageType = List; SourceTable = "LV Mode";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin CurrPage.LookupMode(true); end;
}
table 69863 "LV Mode" { LookupPageId = "LV Modes"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
table 69864 "LV Pair" { LookupPageId = "LV Pairs"; fields { field(1; A; Code[10]) { } field(2; B; Code[10]) { } } keys { key(PK; A, B) { } } }
page 69870 "LV Pairs"
{
    PageType = List; SourceTable = "LV Pair";
    layout { area(Content) { repeater(R) { field(A; Rec.A) { } } } }
}
page 69871 "LV More"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(Mode; Mode) { TableRelation = "LV Mode"; }
            field(Pair; Pair) { TableRelation = "LV Pair".B; }
            field(Same; Same) { TableRelation = "LV Shade"."Code"; trigger OnValidate() begin end; }
            field(Gone; Gone) { TableRelation = "LV Mode2"; }
        }
    }
    trigger OnOpenPage() begin Pair := 'X'; Same := 'BLUE'; Gone := 'X'; end;
    var Mode: Code[10]; Pair: Code[10]; Same: Code[10]; Gone: Code[10];
}
table 69865 "LV Mode2" { LookupPageId = "LV Modes2"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
page 69872 "LV Modes2"
{
    PageType = List; SourceTable = "LV Mode2";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
}
table 69873 "LV Cut" { LookupPageId = "LV Cuts"; fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
page 69873 "LV Cuts"
{
    PageType = List; SourceTable = "LV Cut";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetFilter(Code, '<>X'); end;
}
table 69874 "LV Tree" { LookupPageId = "LV Trees"; fields { field(1; "Code"; Code[10]) { } field(2; Indent; Integer) { } } keys { key(PK; "Code") { } } }
table 69875 "LV Mid" { LookupPageId = "LV Mids"; fields { field(1; "Code"; Code[10]) { } field(2; HideA; Boolean) { } field(3; HideB; Boolean) { } field(4; HideC; Boolean) { } field(5; Calc; Boolean) { FieldClass = FlowField; CalcFormula = exist("LV Mid" where(Code = field(Code))); } } keys { key(PK; "Code") { } } }
page 69877 "LV Mids"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
}
page 69878 "LV Lates"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin if Rec.Code = 'GREEN' then Rec.SetFilter(Code, '<>GREEN'); end;
    trigger OnClosePage() begin Rec.SetRange(Code); end;
}
page 69879 "LV Kepts"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin if Rec.Code = 'GREEN' then Rec.SetFilter(Code, '<>GREEN'); end;
}
page 69866 "LV Rows"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnAfterGetCurrRecord() begin if Rec.Code = 'BLUE' then Rec.SetFilter(Code, '<>GREEN') else Rec.SetRange(Code); end;
}
page 69880 "LV Vetoes"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin Rec.SetRange(Code, 'GREEN'); exit(true); end;
}
page 69881 "LV FindLasts"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetFilter(Code, '<>RED'); Rec.FindLast(); end;
}
page 69882 "LV Grouped"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.FilterGroup(2); Rec.SetFilter(Code, '<>RED'); Rec.FilterGroup(0); end;
}
page 69883 "LV Inits"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnInit() begin end; trigger OnOpenPage() begin Rec.SetFilter(Code, '<>RED'); end;
}
page 69884 "LV Marks"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.FindFirst(); Rec.Mark(true); Rec.MarkedOnly(true); end;
}
page 69885 "LV Shown"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(HideA, false); end;
}
page 69886 "LV Hidden"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(HideB, false); end;
}
table 69887 "LV Fold" { LookupPageId = "LV Folds"; fields { field(1; "Code"; Code[10]) { } field(2; Indent; Integer) { } } keys { key(PK; "Code") { } } }
page 69887 "LV Folds"
{
    PageType = List; SourceTable = "LV Fold";
    layout { area(Content) { repeater(R) { IndentationColumn = Rec.Indent; ShowAsTree = true; TreeInitialState = CollapseAll; field("Code"; Rec.Code) { } } } }
}
page 69888 "LV Moves"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(HideA, false); if Rec.Code <> '' then Rec.FindFirst(); end;
}
page 69889 "LV ByKey"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetFilter(Code, '<>RED'); end;
}
page 69890 "LV NoneShown"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(HideC, false); end;
}
table 69891 "LV Pair Fold" { LookupPageId = "LV Pair Folds"; fields { field(1; "Code"; Code[10]) { } field(2; Indent; Integer) { } } keys { key(PK; "Code", Indent) { } } }
page 69891 "LV Pair Folds"
{
    PageType = List; SourceTable = "LV Pair Fold";
    layout { area(Content) { repeater(R) { IndentationColumn = Rec.Indent; ShowAsTree = true; TreeInitialState = CollapseAll; field("Code"; Rec.Code) { } } } }
}
page 69892 "LV Empty Sourced"
{
    PageType = Card; SourceTable = "LV Fold";
    layout { area(Content) { field(Named; Named) { TableRelation = "LV Shade"."Code"; } } }
    var Named: Text[10];
}
page 69893 "LV TwoRanges"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(HideA, false); Rec.SetRange(HideB, false); end;
}
page 69894 "LV ByFlow"
{
    PageType = List; SourceTable = "LV Mid";
    layout { area(Content) { repeater(R) { field("Code"; Rec.Code) { } } } }
    trigger OnOpenPage() begin Rec.SetRange(Calc, true); end;
}
page 69874 "LV Trees"
{
    PageType = List; SourceTable = "LV Tree";
    layout { area(Content) { repeater(R) { IndentationColumn = Rec.Indent; ShowAsTree = true; field("Code"; Rec.Code) { } } } }
}
page 69875 "LV Sourced"
{
    PageType = Card; SourceTable = "LV Shade";
    layout { area(Content) { field(Named; Named) { TableRelation = "LV Shade"."Code"; } field(Short; Short) { TableRelation = "LV Shade"."Code"; } } }
    var Named: Text[10]; Short: Text[2];
}
page 69876 "LV Openers"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(Cut; Cut) { TableRelation = "LV Cut"; }
            field(Tree; Tree) { TableRelation = "LV Tree"; }
            field(Row; Row) { TableRelation = "LV Mid"; LookupPageId = "LV Rows"; }
            field(Veto; Veto) { TableRelation = "LV Mid"; LookupPageId = "LV Vetoes"; }
            field(Last; Last) { TableRelation = "LV Mid"; LookupPageId = "LV FindLasts"; }
            field(Grouped; Grouped) { TableRelation = "LV Mid"; LookupPageId = "LV Grouped"; }
            field(Inited; Inited) { TableRelation = "LV Mid"; LookupPageId = "LV Inits"; }
            field(Marked; Marked) { TableRelation = "LV Mid"; LookupPageId = "LV Marks"; }
            field(Shown; Shown) { TableRelation = "LV Mid"; LookupPageId = "LV Shown"; }
            field(Hidden; Hidden) { TableRelation = "LV Mid"; LookupPageId = "LV Hidden"; }
            field(Fold; Fold) { TableRelation = "LV Fold"; }
            field(Moves; Moves) { TableRelation = "LV Mid"; LookupPageId = "LV Moves"; }
            field(ByKey; ByKey) { TableRelation = "LV Mid"; LookupPageId = "LV ByKey"; }
            field(NoneShown; NoneShown) { TableRelation = "LV Mid"; LookupPageId = "LV NoneShown"; }
            field(Missing; Missing) { TableRelation = "LV Mid"; LookupPageId = "LV Shown"; }
            field(PairFold; PairFold) { TableRelation = "LV Pair Fold"."Code"; }
            field(Two; Two) { TableRelation = "LV Mid"; LookupPageId = "LV TwoRanges"; }
            field(Flow; Flow) { TableRelation = "LV Mid"; LookupPageId = "LV ByFlow"; }
            field(Mid; Mid) { TableRelation = "LV Mid"; }
            field(Late; Late) { TableRelation = "LV Mid"; LookupPageId = "LV Lates"; }
            field(Kept; Kept) { TableRelation = "LV Mid"; LookupPageId = "LV Kepts"; }
        }
    }
    var Cut: Code[10]; Tree: Code[10]; Mid: Code[10]; Late: Code[10]; Kept: Code[10]; Row: Code[10]; Veto: Code[10]; Shown: Code[10]; Hidden: Code[10]; Fold: Code[10]; Moves: Code[10]; ByKey: Code[10]; NoneShown: Code[10]; Missing: Code[10]; PairFold: Code[10]; Two: Code[10]; Flow: Code[10]; Last: Code[10]; Grouped: Code[10]; Inited: Code[10]; Marked: Code[10];
    trigger OnOpenPage() begin Mid := 'GREEN'; Shown := 'GREEN'; Hidden := 'GREEN'; Fold := 'B1'; Moves := 'GREEN'; ByKey := 'GREEN'; NoneShown := 'GREEN'; Missing := 'NONE'; Two := 'GREEN'; Flow := 'GREEN'; Last := 'GREEN'; Grouped := 'GREEN'; Inited := 'GREEN'; Marked := 'GREEN'; Late := 'GREEN'; Kept := 'GREEN'; end;
}
codeunit 69866 "LV Tests"
{
    Subtype = Test;

    local procedure Seed()
    var S: Record "LV Shade";
    begin
        S.DeleteAll();
        S.Code := 'BLUE'; S.Insert();
        S.Code := 'RED'; S.Insert();
    end;

    [ModalPageHandler]
    procedure Pick(var L: TestPage "LV Shades")
    begin
        L.Last(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Walk(var L: TestPage "LV Shades")
    begin
        L.First(); L.Next(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure First(var L: TestPage "LV Shades")
    begin
        L.First(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Modes(var L: TestPage "LV Modes")
    begin
    end;

    [ModalPageHandler]
    procedure Pairs(var L: TestPage "LV Pairs")
    begin
    end;

    [ModalPageHandler]
    procedure Modes2(var L: TestPage "LV Modes2")
    begin
    end;

    [ModalPageHandler]
    procedure Cuts(var L: TestPage "LV Cuts")
    begin
    end;

    local procedure SeedMid()
    var M: Record "LV Mid";
    begin
        M.DeleteAll();
        M.HideC := true;
        M.Code := 'BLUE'; M.Insert();
        M.Code := 'GREEN'; M.HideB := true; M.Insert();
        M.Code := 'RED'; M.HideB := false; M.HideA := true; M.Insert();
    end;

    [ModalPageHandler]
    procedure Mids(var L: TestPage "LV Mids")
    begin
        if L.Code.Value <> 'GREEN' then
            Error('opened on %1', L.Code.Value);
    end;

    [ModalPageHandler]
    procedure Lates(var L: TestPage "LV Lates")
    begin
    end;

    [ModalPageHandler]
    procedure Kepts(var L: TestPage "LV Kepts")
    begin
    end;

    [ModalPageHandler]
    procedure Rows(var L: TestPage "LV Rows")
    begin
        L.First(); L.Next(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Vetoes(var L: TestPage "LV Vetoes")
    begin
    end;

    [ModalPageHandler]
    procedure FindLasts(var L: TestPage "LV FindLasts")
    begin
    end;

    [ModalPageHandler]
    procedure Grouped(var L: TestPage "LV Grouped")
    begin
    end;

    [ModalPageHandler]
    procedure Inits(var L: TestPage "LV Inits")
    begin
    end;

    [ModalPageHandler]
    procedure Marks(var L: TestPage "LV Marks")
    begin
    end;

    [ModalPageHandler]
    procedure Shown(var L: TestPage "LV Shown")
    begin
        if L.Code.Value <> 'GREEN' then
            Error('opened on %1', L.Code.Value);
    end;

    [ModalPageHandler]
    procedure Hidden(var L: TestPage "LV Hidden")
    begin
        if L.Code.Value <> 'BLUE' then
            Error('opened on %1', L.Code.Value);
    end;

    [ModalPageHandler]
    procedure Folds(var L: TestPage "LV Folds")
    begin
        if L.Code.Value <> 'A' then
            Error('opened on %1', L.Code.Value);
    end;

    local procedure SeedFold()
    var F: Record "LV Fold";
    begin
        F.DeleteAll();
        F.Code := 'A'; F.Insert();
        F.Code := 'B1'; F.Indent := 1; F.Insert();
    end;

    [ModalPageHandler]
    procedure Moves(var L: TestPage "LV Moves")
    begin
    end;

    [ModalPageHandler]
    procedure ByKey(var L: TestPage "LV ByKey")
    begin
    end;

    [ModalPageHandler]
    procedure NoneShown(var L: TestPage "LV NoneShown")
    begin
    end;

    [ModalPageHandler]
    procedure PairFolds(var L: TestPage "LV Pair Folds")
    begin
    end;

    [ModalPageHandler]
    procedure TwoRanges(var L: TestPage "LV TwoRanges")
    begin
        if L.Code.Value <> 'BLUE' then
            Error('opened on %1', L.Code.Value);
    end;

    [ModalPageHandler]
    procedure ByFlow(var L: TestPage "LV ByFlow")
    begin
    end;

    [ModalPageHandler]
    procedure Trees(var L: TestPage "LV Trees")
    begin
    end;

    [ModalPageHandler]
    procedure Seek(var L: TestPage "LV Shades")
    begin
        L.GoToKey('RED'); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Act(var L: TestPage "LV Shades")
    begin
        L.Noop.Invoke(); L.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure Fail(var L: TestPage "LV Shades")
    begin
        Error('stop');
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure Served()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
        if P.Plain.Value <> 'RED' then
            Error('got %1', P.Plain.Value);
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure InAGroup()
    var P: TestPage "LV Dialog";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure TextOnSourceCard()
    var P: TestPage "LV Sourced";
    begin
        Seed();
        P.OpenEdit();
        P.Named.Lookup();
    end;

    [Test]
    [HandlerFunctions('TwoRanges')]
    procedure FilteredByTwoFields()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Two.Lookup();
        if P.Two.Value <> 'BLUE' then
            Error('got %1', P.Two.Value);
    end;

    [Test]
    [HandlerFunctions('Shown')]
    procedure FilteredHeldShown()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Shown.Lookup();
        if P.Shown.Value <> 'GREEN' then
            Error('got %1', P.Shown.Value);
    end;

    [Test]
    [HandlerFunctions('Hidden')]
    procedure FilteredHeldHidden()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Hidden.Lookup();
        if P.Hidden.Value <> 'BLUE' then
            Error('got %1', P.Hidden.Value);
    end;

    [Test]
    [HandlerFunctions('Folds')]
    procedure FoldedHeldChild()
    var P: TestPage "LV Openers";
    begin
        SeedFold();
        P.OpenEdit();
        P.Fold.Lookup();
        if P.Fold.Value <> 'A' then
            Error('got %1', P.Fold.Value);
    end;

    [Test]
    [HandlerFunctions('Mids')]
    procedure HeldMiddleKey()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Mid.Lookup();
        if P.Mid.Value <> 'GREEN' then
            Error('got %1', P.Mid.Value);
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure HostPageType()
    var P: TestPage "LV Plus";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure InRepeater()
    var P: TestPage "LV Repeated";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure NumberVariable()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Number.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure FieldOutsideTheKey()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.ByName.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure WhereRelation()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Filtered.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure ListWithOnFindRecord()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Find.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure ListWithModifyAllowedAndOnOpenPage()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Fix.Lookup();
    end;

    [Test]
    [HandlerFunctions('Act')]
    procedure ActionInTheHandler()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure MoveNoCellHas()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Fail')]
    procedure HandlerError()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure OnAfterLookupError()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Fails.Lookup();
    end;

    [Test]
    [HandlerFunctions('First')]
    procedure ValueTooLong()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Short.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure InAReadOnlyGroup()
    var P: TestPage "LV Dialog";
    begin
        Seed();
        P.OpenEdit();
        P.Shut_.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure EditableSetTrue()
    var P: TestPage "LV Dialog";
    begin
        Seed();
        P.OpenEdit();
        P.Open_.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure HeldText()
    var P: TestPage "LV Dialog";
    begin
        Seed();
        P.OpenEdit();
        P.Held.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure DialogOpenedToView()
    var P: TestPage "LV Dialog";
    begin
        Seed();
        P.OpenView();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure HostNotEditable()
    var P: TestPage "LV Locked";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Seek')]
    procedure GoToKeyInTheHandler()
    var P: TestPage "LV Card";
    begin
        Seed();
        P.OpenEdit();
        P.Plain.Lookup();
    end;

    [Test]
    [HandlerFunctions('Modes')]
    procedure ListSetsLookupMode()
    var P: TestPage "LV More";
    begin
        Seed();
        P.OpenEdit();
        P.Mode.Lookup();
    end;

    [Test]
    [HandlerFunctions('Pairs')]
    procedure HeldOnPairKey()
    var P: TestPage "LV More";
    begin
        Seed();
        P.OpenEdit();
        P.Pair.Lookup();
    end;

    [Test]
    [HandlerFunctions('First')]
    procedure SamePickWithTriggers()
    var P: TestPage "LV More";
    begin
        Seed();
        P.OpenEdit();
        P.Same.Lookup();
    end;

    [Test]
    [HandlerFunctions('Modes2')]
    procedure EmptyListHeldValue()
    var P: TestPage "LV More";
    begin
        Seed();
        P.OpenEdit();
        P.Gone.Lookup();
    end;

    [Test]
    [HandlerFunctions('Cuts')]
    procedure ListFiltersInOpen()
    var P: TestPage "LV Openers";
    begin
        Seed();
        P.OpenEdit();
        P.Cut.Lookup();
    end;

    [Test]
    [HandlerFunctions('Trees')]
    procedure TreeList()
    var P: TestPage "LV Openers";
    begin
        Seed();
        P.OpenEdit();
        P.Tree.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure LongTextOnSourceCard()
    var P: TestPage "LV Sourced";
    begin
        Seed();
        P.OpenEdit();
        P.Short.Lookup();
    end;

    [Test]
    [HandlerFunctions('Lates')]
    procedure FilterClearedAtClose()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Late.Lookup();
    end;

    [Test]
    [HandlerFunctions('Kepts')]
    procedure FilterOnSecondOpen()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Kept.Lookup();
    end;

    [Test]
    [HandlerFunctions('Rows')]
    procedure FilterFromARowTrigger()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Row.Lookup();
    end;

    [Test]
    [HandlerFunctions('Vetoes')]
    procedure FilterFromQueryClose()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Veto.Lookup();
    end;

    [Test]
    [HandlerFunctions('FindLasts')]
    procedure FilterFindLasts()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Last.Lookup();
    end;

    [Test]
    [HandlerFunctions('Grouped')]
    procedure FilterGrouped()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Grouped.Lookup();
    end;

    [Test]
    [HandlerFunctions('Inits')]
    procedure FilterInits()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Inited.Lookup();
    end;

    [Test]
    [HandlerFunctions('Marks')]
    procedure FilterMarks()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Marked.Lookup();
    end;

    [Test]
    [HandlerFunctions('Moves')]
    procedure FilterSecondMoves()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Moves.Lookup();
    end;

    [Test]
    [HandlerFunctions('ByKey')]
    procedure FilterOnKey()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.ByKey.Lookup();
    end;

    [Test]
    [HandlerFunctions('NoneShown')]
    procedure FilterShowsNoRow()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.NoneShown.Lookup();
    end;

    [Test]
    [HandlerFunctions('Shown')]
    procedure FilterHeldNoRow()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Missing.Lookup();
    end;

    [Test]
    [HandlerFunctions('PairFolds')]
    procedure TreeTwoKeys()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.PairFold.Lookup();
    end;

    [Test]
    [HandlerFunctions('Folds')]
    procedure TreeFirstRowIndented()
    var P: TestPage "LV Openers";
    begin
        SeedIndented();
        P.OpenEdit();
        P.Fold.Lookup();
    end;

    [Test]
    [HandlerFunctions('Walk')]
    procedure TextOnEmptySourceCard()
    var P: TestPage "LV Empty Sourced"; F: Record "LV Fold";
    begin
        Seed();
        F.DeleteAll();
        P.OpenEdit();
        P.Named.Lookup();
    end;

    local procedure SeedIndented()
    var F: Record "LV Fold";
    begin
        F.DeleteAll();
        F.Code := 'B1'; F.Indent := 1; F.Insert();
    end;

    [Test]
    [HandlerFunctions('ByFlow')]
    procedure FilterOnFlowField()
    var P: TestPage "LV Openers";
    begin
        SeedMid();
        P.OpenEdit();
        P.Flow.Lookup();
    end;
}
"#;

#[test]
fn a_variable_control_lookup_is_served_only_in_the_measured_shape() {
    use al_testrun::Outcome;
    let outcomes = al_testkit::outcomes_in(SRC, "LV Tests");
    let of = |name: &str| {
        outcomes
            .iter()
            .find(|(n, _)| n == name)
            .map(|(_, o)| o.clone())
            .expect(name)
    };
    assert_eq!(of("Served"), Outcome::Pass);
    assert_eq!(of("InAGroup"), Outcome::Pass);
    for name in [
        "TextOnSourceCard",
        "FilteredHeldShown",
        "FilteredByTwoFields",
        "FilteredHeldHidden",
        "FoldedHeldChild",
    ] {
        assert_eq!(of(name), Outcome::Pass, "{name}");
    }
    assert_eq!(of("HeldMiddleKey"), Outcome::Pass);
    for (name, why) in [
        ("HostPageType", "the host page"),
        ("InRepeater", "the control"),
        ("NumberVariable", "the variable's type or held value"),
        ("HeldText", "the variable's type or held value"),
        ("InAReadOnlyGroup", "the control"),
        ("EditableSetTrue", "the control"),
        ("DialogOpenedToView", "the host page"),
        ("HostNotEditable", "the host page"),
        ("GoToKeyInTheHandler", "what the handler did on the lookup page"),
        ("ListSetsLookupMode", "LookupMode set on a variable control"),
        ("ListFiltersInOpen", "a lookup page that filters its rows as it opens"),
        (
            "FilterClearedAtClose",
            "a lookup page that filters its rows as it opens",
        ),
        ("FilterOnSecondOpen", "a lookup page that filters its rows as it opens"),
        (
            "FilterFromARowTrigger",
            "a lookup page that filters its rows as it opens",
        ),
        (
            "FilterFromQueryClose",
            "a lookup page that filters its rows as it opens",
        ),
        ("TreeList", "the lookup page"),
        ("FilterSecondMoves", "a lookup page that filters its rows as it opens"),
        ("FilterOnFlowField", "a lookup page that filters its rows as it opens"),
        ("FilterOnKey", "a lookup page that filters its rows as it opens"),
        ("FilterShowsNoRow", "a lookup page that filters its rows as it opens"),
        ("FilterHeldNoRow", "a lookup page that filters its rows as it opens"),
        ("TreeTwoKeys", "a tree on this table or lookup page"),
        ("TreeFirstRowIndented", "a tree on this table or lookup page"),
        ("TextOnEmptySourceCard", "the variable's type or held value"),
        ("LongTextOnSourceCard", "a picked value the variable does not take"),
        ("FilterFindLasts", "a lookup page that filters its rows as it opens"),
        ("FilterGrouped", "a lookup page that filters its rows as it opens"),
        ("FilterInits", "a lookup page that filters its rows as it opens"),
        ("FilterMarks", "a lookup page that filters its rows as it opens"),
        ("HeldOnPairKey", "a held value on this table or lookup page"),
        ("SamePickWithTriggers", "a pick of the held value"),
        ("EmptyListHeldValue", "a lookup page with no row to pick"),
        ("FieldOutsideTheKey", "the relation"),
        ("WhereRelation", "the relation"),
        ("ListWithOnFindRecord", "the lookup page"),
        ("ListWithModifyAllowedAndOnOpenPage", "the lookup page"),
        ("ActionInTheHandler", "what the handler did on the lookup page"),
        ("MoveNoCellHas", "what the handler did on the lookup page"),
        ("HandlerError", "an error out of the lookup page"),
        ("OnAfterLookupError", "an error out of OnAfterLookup"),
        ("ValueTooLong", "a picked value the variable does not take"),
    ] {
        let outcome = of(name);
        assert!(
            matches!(&outcome, Outcome::NotRun(reason) if reason.to_string().contains(why)),
            "{name}: {outcome:?}"
        );
    }
}
