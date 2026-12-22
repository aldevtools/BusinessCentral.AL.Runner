// Round 8 (review of PR 10503 at 7b3d0a90e2, HIGH 1; corpus PR 2058 at c322d074, HandedFilterCardLanding.al:125-:215, :853-:973). The
// cells run `Rec.SetRange(Flag, true); Rec.Txt := 'M'; Rec.Modify();` and `Rec.Flag := true; Rec.Modify();` on a table with no trigger
// and no subscriber, with literals, and `Get`, `Next`, `FindFirst` and `FindLast` on Rec. Every row below changes one fact of that
// and is an observation: main and the head must answer alike. Rows 1 to 4: Flag false, true, false, true.

// A table with an OnModify trigger whose work is chosen by the text of the row (`DEL`, `INS`, `REN`).
table 52023 "TF3 Mod Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Other: Record "TF3 Mod Row";
    begin
        case Rec.Txt of
            'DEL':
                if Other.Get(Rec.Id) then
                    Other.Delete();
            'DELN':
                if Other.Get(2) then
                    Other.Delete();
            'INS':
                begin
                    Other.Id := 9;
                    Other.Insert();
                end;
            'REN':
                if Other.Get(3) then
                    Other.Rename(8);
        end;
    end;
}

// A table without a trigger and two subscribers of its modify events, with the same work.
table 52024 "TF3 Sub Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 52025 "TF3 Row Subscribers"
{
    EventSubscriberInstance = StaticAutomatic;

    local procedure Work(var Rec: Record "TF3 Sub Row")
    var
        Other: Record "TF3 Sub Row";
    begin
        case Rec.Txt of
            'BDEL', 'ADEL':
                if Other.Get(Rec.Id) then
                    Other.Delete();
            'BDELN', 'ADELN':
                if Other.Get(2) then
                    Other.Delete();
            'BINS', 'AINS':
                begin
                    Other.Id := 9;
                    Other.Insert();
                end;
            'BREN', 'AREN':
                if Other.Get(3) then
                    Other.Rename(8);
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"TF3 Sub Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "TF3 Sub Row"; var xRec: Record "TF3 Sub Row"; RunTrigger: Boolean)
    begin
        if CopyStr(Rec.Txt, 1, 1) = 'B' then
            Work(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"TF3 Sub Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "TF3 Sub Row"; var xRec: Record "TF3 Sub Row"; RunTrigger: Boolean)
    begin
        if CopyStr(Rec.Txt, 1, 1) = 'A' then
            Work(Rec);
    end;
}

page 52026 "TF3 Mod Card"
{
    PageType = Card;
    SourceTable = "TF3 Mod Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(TxtCtl; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ModDel)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'DEL';
                    Rec.Modify(true);
                end;
            }
            action(ModDelNext)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'DELN';
                    Rec.Modify(true);
                end;
            }
            action(ModIns)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'INS';
                    Rec.Modify(true);
                end;
            }
            action(ModRen)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'REN';
                    Rec.Modify(true);
                end;
            }
            action(ModPlainNoTrigger)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
        }
    }
}

page 52027 "TF3 Modify Sub Card"
{
    PageType = Card;
    SourceTable = "TF3 Sub Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(TxtCtl; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ModBeforeDel)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'BDEL';
                    Rec.Modify();
                end;
            }
            action(ModBeforeDelNext)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'BDELN';
                    Rec.Modify();
                end;
            }
            action(ModAfterDelNext)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'ADELN';
                    Rec.Modify();
                end;
            }
            action(ModBeforeIns)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'BINS';
                    Rec.Modify();
                end;
            }
            action(ModAfterDel)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'ADEL';
                    Rec.Modify();
                end;
            }
            action(ModAfterRen)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'AREN';
                    Rec.Modify();
                end;
            }
        }
    }
}

codeunit 52028 "TF3 Round8 Tests"
{
    Subtype = Test;

    local procedure SeedMod()
    var
        R: Record "TF3 Mod Row";
    begin
        R.DeleteAll();
        R.Id := 1; R.Flag := false; R.Insert();
        R.Id := 2; R.Flag := true; R.Insert();
        R.Id := 3; R.Flag := false; R.Insert();
        R.Id := 4; R.Flag := true; R.Insert();
    end;

    local procedure SeedSub()
    var
        R: Record "TF3 Sub Row";
    begin
        R.DeleteAll();
        R.Id := 1; R.Flag := false; R.Insert();
        R.Id := 2; R.Flag := true; R.Insert();
        R.Id := 3; R.Flag := false; R.Insert();
        R.Id := 4; R.Flag := true; R.Insert();
    end;

    // OnModify of the table runs with Modify(true): it deletes the shown row, inserts a row, renames another.
    [Test]
    procedure ModifyTrue_OnModifyDeletes()
    var
        C: TestPage "TF3 Mod Card";
    begin
        SeedMod();
        C.OpenView();
        C.ModDel.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // The same, deleting the row the filter lands on.
    [Test]
    procedure ModifyTrue_OnModifyDeletesTheNextMatch()
    var
        C: TestPage "TF3 Mod Card";
    begin
        SeedMod();
        C.OpenView();
        C.ModDelNext.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ModifyTrue_OnModifyInserts()
    var
        C: TestPage "TF3 Mod Card";
    begin
        SeedMod();
        C.OpenView();
        C.ModIns.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ModifyTrue_OnModifyRenames()
    var
        C: TestPage "TF3 Mod Card";
    begin
        SeedMod();
        C.OpenView();
        C.ModRen.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // Modify() of the cells on the same table: the table has an OnModify trigger the cells' table does not have.
    [Test]
    procedure ModifyPlain_TableHasOnModify()
    var
        C: TestPage "TF3 Mod Card";
    begin
        SeedMod();
        C.OpenView();
        C.ModPlainNoTrigger.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // Subscribers of OnBeforeModifyEvent and OnAfterModifyEvent.
    [Test]
    procedure BeforeModifySubscriber_Deletes()
    var
        C: TestPage "TF3 Modify Sub Card";
    begin
        SeedSub();
        C.OpenView();
        C.ModBeforeDel.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure BeforeModifySubscriber_DeletesTheNextMatch()
    var
        C: TestPage "TF3 Modify Sub Card";
    begin
        SeedSub();
        C.OpenView();
        C.ModBeforeDelNext.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AfterModifySubscriber_DeletesTheNextMatch()
    var
        C: TestPage "TF3 Modify Sub Card";
    begin
        SeedSub();
        C.OpenView();
        C.ModAfterDelNext.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure BeforeModifySubscriber_Inserts()
    var
        C: TestPage "TF3 Modify Sub Card";
    begin
        SeedSub();
        C.OpenView();
        C.ModBeforeIns.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AfterModifySubscriber_Deletes()
    var
        C: TestPage "TF3 Modify Sub Card";
    begin
        SeedSub();
        C.OpenView();
        C.ModAfterDel.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AfterModifySubscriber_Renames()
    var
        C: TestPage "TF3 Modify Sub Card";
    begin
        SeedSub();
        C.OpenView();
        C.ModAfterRen.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // The plain table, a statement of the cells changed in one fact each.
    [Test]
    procedure PlainTable_AssignOtherRecordThenModifyIt()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignOtherModifyAct.Invoke();
        Error('OBS %1 %2', C.IdCtl.Value(), R.Count());
    end;

    [Test]
    procedure PlainTable_AssignFromField_ThenModify()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignFromFieldAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // Arguments of record methods that are not literals: the cells pass literals only.
    [Test]
    procedure PlainTable_SetRangeFromVariable()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetRangeFromVarAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PlainTable_GetFromField()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GetFromFieldAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PlainTable_ModifyTrue()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyTrueAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PlainTable_GetOtherRecord()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GetOtherAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PlainTable_NextOtherRecord()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.NextOtherAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PlainTable_ModifyOtherRecord()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyOtherAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PlainTable_ByValueCopyThenModify()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ModifyCopyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
