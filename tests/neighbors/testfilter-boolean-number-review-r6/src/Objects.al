table 52060 "R6 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Shown; Boolean) { }
        field(4; Txt; Text[30]) { }
        field(5; Opt; Option) { OptionMembers = Quote,"Order",Invoice; }
        field(6; Num; Integer) { }
        field(7; Tag; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false); Add(4, true);
    end;

    // Rows 1 and 3 do not pass Flag = true; the only row that does is row 2.
    procedure SeedMatchBefore()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false);
    end;

    procedure SeedNoMatch()
    begin
        DeleteAll();
        Add(1, false); Add(2, false);
    end;

    local procedure Add(NewId: Integer; NewFlag: Boolean)
    var
        Row: Record "R6 Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Insert();
    end;
}

table 52061 "R6 Code Row"
{
    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add('A', false); Add('B', true); Add('C', false); Add('D', true);
    end;

    local procedure Add(NewId: Code[10]; NewFlag: Boolean)
    var
        Row: Record "R6 Code Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Insert();
    end;
}

page 52062 "R6 Code Card"
{
    PageType = Card;
    SourceTable = "R6 Code Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

table 52063 "R6 Date Row"
{
    fields
    {
        field(1; Id; Date) { }
        field(2; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(20260101D, false); Add(20260102D, true); Add(20260103D, false); Add(20260104D, true);
    end;

    local procedure Add(NewId: Date; NewFlag: Boolean)
    var
        Row: Record "R6 Date Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Insert();
    end;
}

page 52064 "R6 Date Card"
{
    PageType = Card;
    SourceTable = "R6 Date Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

table 52065 "R6 Pair Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Sub; Integer) { }
        field(3; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id, Sub) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false); Add(4, true);
    end;

    local procedure Add(NewId: Integer; NewFlag: Boolean)
    var
        Row: Record "R6 Pair Row";
    begin
        Row.Id := NewId;
        Row.Sub := 1;
        Row.Flag := NewFlag;
        Row.Insert();
    end;
}

page 52066 "R6 Pair Card"
{
    PageType = Card;
    SourceTable = "R6 Pair Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

table 52067 "R6 Flagkey Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id, Flag) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false); Add(4, true);
    end;

    local procedure Add(NewId: Integer; NewFlag: Boolean)
    var
        Row: Record "R6 Flagkey Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Insert();
    end;
}

page 52068 "R6 Flagkey Card"
{
    PageType = Card;
    SourceTable = "R6 Flagkey Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

table 52069 "R6 Base Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    begin
        DeleteAll();
        Add(1, false); Add(2, true); Add(3, false); Add(4, true);
    end;

    local procedure Add(NewId: Integer; NewFlag: Boolean)
    var
        Row: Record "R6 Base Row";
    begin
        Row.Id := NewId;
        Row.ExtFlag := NewFlag;
        Row.Insert();
    end;
}

tableextension 52070 "R6 Base Row Ext" extends "R6 Base Row"
{
    fields
    {
        field(52100; ExtFlag; Boolean) { }
    }
}

page 52071 "R6 Ext Field Card"
{
    PageType = Card;
    SourceTable = "R6 Base Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(ExtFlag, true);
                end;
            }
        }
    }
}

table 52072 "R6 Flow Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("R6 Row" where(Id = field(Id), Flag = const(true)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    var
        Src: Record "R6 Row";
        Row: Record "R6 Flow Row";
        I: Integer;
    begin
        Src.Seed();
        DeleteAll();
        for I := 1 to 4 do begin
            Row.Id := I;
            Row.Insert();
        end;
    end;
}

page 52073 "R6 Flow Card"
{
    PageType = Card;
    SourceTable = "R6 Flow Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

codeunit 52074 "R6 Observer"
{
    SingleInstance = true;

    var
        Snapped: Dictionary of [Text, Text];

    // The observer of the cells: the filter text of fields 1 to 3 of a record.
    procedure Snap(Where: Text; var Row: Record "R6 Row")
    var
        No: Integer;
    begin
        for No := 1 to 3 do
            Snapped.Set(Where + Format(No), FilterOf(Row, No));
    end;

    local procedure FilterOf(var Row: Record "R6 Row"; No: Integer): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Row);
        exit(RecRef.Field(No).GetFilter());
    end;
}

codeunit 52075 "R6 Writer"
{
    // Looks like the observer and changes the row, or another row.
    procedure Snap(Where: Text; var Row: Record "R6 Row")
    begin
        Row.Txt := Where;
    end;

    procedure SnapInsert(Where: Text; var Row: Record "R6 Row")
    var
        Other: Record "R6 Row";
    begin
        Other.Id := 7;
        Other.Flag := true;
        Other.Insert();
    end;
}

codeunit 52076 "R6 Noop"
{
    trigger OnRun()
    begin
    end;
}

codeunit 52077 "R6 Observer2"
{
    var
        Snapped: Dictionary of [Text, Text];

    procedure SnapSetRange(Where: Text; var Row: Record "R6 Row")
    begin
        Snapped.Set(Where, 'x');
        Row.SetRange(Id, 1, 9);
    end;

    procedure SnapMessage(Where: Text; var Row: Record "R6 Row")
    begin
        Snapped.Set(Where, 'x');
        Message('x');
    end;

    procedure SnapRun(Where: Text; var Row: Record "R6 Row")
    begin
        Snapped.Set(Where, 'x');
        Codeunit.Run(Codeunit::"R6 Noop");
    end;

    // A recursion that the loop never takes: it is in the body, so the callee refuses.
    procedure SnapRecursive(Where: Text; var Row: Record "R6 Row")
    var
        No: Integer;
    begin
        Snapped.Set(Where, 'x');
        for No := 1 to 0 do
            SnapRecursive(Where, Row);
    end;

    // Six levels of plain calls that only read: served, with no cap on the depth.
    procedure Chain1(Where: Text; var Row: Record "R6 Row")
    begin
        Snapped.Set(Where + '1', 'x');
        Chain2(Where, Row);
    end;

    local procedure Chain2(Where: Text; var Row: Record "R6 Row")
    begin
        Chain3(Where, Row);
    end;

    local procedure Chain3(Where: Text; var Row: Record "R6 Row")
    begin
        Chain4(Where, Row);
    end;

    local procedure Chain4(Where: Text; var Row: Record "R6 Row")
    begin
        Chain5(Where, Row);
    end;

    local procedure Chain5(Where: Text; var Row: Record "R6 Row")
    begin
        Chain6(Where, Row);
    end;

    local procedure Chain6(Where: Text; var Row: Record "R6 Row")
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Row);
        Snapped.Set(Where + '6', Format(RecRef.Field(1).GetFilter()));
    end;
}

page 52078 "R6 Card"
{
    PageType = Card;
    SourceTable = "R6 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(WlSetRange)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(WlModifyTxt)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(OrdModifyAfterFindFirst)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(OrdModifyAfterGet)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(OrdModifyAfterNext)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.Next() = 0 then;
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(OrdFlagFalseModify)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Flag := false;
                    Rec.Modify();
                end;
            }
            action(OrdUpdateAfterGet)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Get(1);
                    CurrPage.Update(false);
                end;
            }
            action(OrdModifyThenUpdate)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify();
                    CurrPage.Update(false);
                end;
            }
            action(OrdFindFirstBeforeSetRange)
            {
                trigger OnAction()
                begin
                    if Rec.FindFirst() then;
                    Rec.SetRange(Flag, true);
                end;
            }
            action(OrdSetRangeTwice)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.SetRange(Flag, true);
                end;
            }
            action(OrdFindFirstFindLast)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    if Rec.FindFirst() then;
                    if Rec.FindLast() then;
                end;
            }
            action(RefRoundTrip)
            {
                trigger OnAction()
                var
                    L: RecordRef;
                begin
                    Rec.SetRange(Flag, true);
                    L.GetTable(Rec);
                    L.SetTable(Rec);
                end;
            }
            action(CallSetRange)
            {
                trigger OnAction()
                begin
                    Helper();
                end;
            }
            action(CallSetRangeBare)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Noop();
                end;
            }
            action(CallTwice)
            {
                trigger OnAction()
                var
                    L: RecordRef;
                begin
                    Rec.SetRange(Flag, true);
                    Helper2();
                    L.GetTable(Rec);
                    Helper2();
                    L.SetTable(Rec);
                end;
            }
            action(Loop)
            {
                trigger OnAction()
                var
                    L: RecordRef;
                    I: Integer;
                begin
                    Rec.SetRange(Flag, true);
                    L.GetTable(Rec);
                    for I := 1 to 2 do begin
                        L.SetTable(Rec);
                        if Rec.Next() = 0 then;
                    end;
                end;
            }
            action(VarText)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    SetTxt(Rec.Txt);
                    Rec.Modify();
                end;
            }
            action(VarOption)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    SetOpt(Rec.Opt);
                    Rec.Modify();
                end;
            }
            action(VarInteger)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    SetInt(Rec.Num);
                    Rec.Modify();
                end;
            }
            action(VarKey)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    SetInt(Rec.Id);
                end;
            }
            action(VarFormatted)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    SetFmt(Rec.Txt, 5);
                    Rec.Modify();
                end;
            }
            action(VarReadOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Peek(Rec.Txt);
                end;
            }
            action(IdOnly)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                end;
            }
            action(IdFindFirst)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    if Rec.FindFirst() then;
                end;
            }
            action(IdFindLast)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    if Rec.FindLast() then;
                end;
            }
            action(IdNext)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    if Rec.Next() = 0 then;
                end;
            }
            action(IdGetOne)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    Rec.Get(1);
                end;
            }
            action(IdGetMissing)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    if Rec.Get(99) then;
                end;
            }
            action(IdModifyTxt)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(IdUpdate)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3);
                    CurrPage.Update(false);
                end;
            }
            action(IdSetFilter)
            {
                trigger OnAction()
                begin
                    Rec.SetFilter(Id, '3');
                end;
            }
            action(IdRange)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Id, 3, 4);
                end;
            }
            action(ObserveRead)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.Snap('action', Rec);
                end;
            }
            action(ObserveWritesField)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Wr.Snap('action', Rec);
                end;
            }
            action(ObserveInserts)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Wr.SnapInsert('action', Rec);
                end;
            }
            action(ObserveSetRange)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs2.SnapSetRange('action', Rec);
                end;
            }
            action(ObserveMessage)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs2.SnapMessage('action', Rec);
                end;
            }
            action(ObserveCodeunitRun)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs2.SnapRun('action', Rec);
                end;
            }
            action(ObserveRecursive)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs2.SnapRecursive('action', Rec);
                end;
            }
            action(ObserveDeepChain)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs2.Chain1('action', Rec);
                end;
            }
            action(ObserveOtherText)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Obs.Snap('other', Rec);
                end;
            }
        }
    }

    local procedure Helper()
    begin
        Rec.SetRange(Flag, true);
    end;

    local procedure Noop()
    begin
    end;

    local procedure Helper2()
    begin
        Rec.Get(2);
    end;

    local procedure SetTxt(var T: Text)
    begin
        T := 'M';
    end;

    local procedure SetOpt(var O: Option Quote,"Order",Invoice)
    begin
        O := O::Invoice;
    end;

    local procedure SetInt(var N: Integer)
    begin
        N := 7;
    end;

    local procedure SetFmt(var T: Text; N: Integer)
    begin
        T := Format(N);
    end;

    local procedure Peek(var T: Text)
    begin
        if T = '' then;
    end;

    var
        Obs: Codeunit "R6 Observer";
        Wr: Codeunit "R6 Writer";
        Obs2: Codeunit "R6 Observer2";
}

page 52079 "R6 Prop InsertAllowedFalse"
{
    PageType = Card;
    SourceTable = "R6 Row";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52080 "R6 Prop ModifyAllowedFalse"
{
    PageType = Card;
    SourceTable = "R6 Row";
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52081 "R6 Prop DeleteAllowedFalse"
{
    PageType = Card;
    SourceTable = "R6 Row";
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52082 "R6 Prop DelayedInsertTrue"
{
    PageType = Card;
    SourceTable = "R6 Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52083 "R6 Prop AutoSplitKeyTrue"
{
    PageType = Card;
    SourceTable = "R6 Row";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52084 "R6 Prop SourceTableViewSorting"
{
    PageType = Card;
    SourceTable = "R6 Row";
    SourceTableView = sorting(Id);

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52085 "R6 Prop SourceTableViewWhere"
{
    PageType = Card;
    SourceTable = "R6 Row";
    SourceTableView = where(Id = filter(>0));

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52086 "R6 Prop EditableFalse"
{
    PageType = Card;
    SourceTable = "R6 Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

page 52087 "R6 Ext Card"
{
    PageType = Card;
    SourceTable = "R6 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetFlagAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(BeforeEmptyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(BeforeDeleteNextAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(BeforeSetRangeFalseAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(AfterEmptyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(AfterDeleteNextAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
            action(AfterModifyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

pageextension 52088 "R6 Ext Card Ext" extends "R6 Ext Card"
{
    actions
    {
        modify(BeforeEmptyAct)
        {
            trigger OnBeforeAction()
            begin

            end;
        }
        modify(BeforeDeleteNextAct)
        {
            trigger OnBeforeAction()
                    var
                        Other: Record "R6 Row";
            begin
                        Other.Get(2);
                        Other.Delete();
            end;
        }
        modify(BeforeSetRangeFalseAct)
        {
            trigger OnBeforeAction()
            begin
                        Rec.SetRange(Flag, false);
            end;
        }
        modify(AfterEmptyAct)
        {
            trigger OnAfterAction()
            begin

            end;
        }
        modify(AfterDeleteNextAct)
        {
            trigger OnAfterAction()
                    var
                        Other: Record "R6 Row";
            begin
                        Other.Get(2);
                        Other.Delete();
            end;
        }
        modify(AfterModifyAct)
        {
            trigger OnAfterAction()
                    var
                        Other: Record "R6 Row";
            begin
                        Other.Get(3);
                        Other.Txt := 'X';
                        Other.Modify();
            end;
        }
    }
}
