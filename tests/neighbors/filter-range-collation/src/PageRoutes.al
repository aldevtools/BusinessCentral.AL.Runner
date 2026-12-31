// Which spelling of an equal key the saves of a page leave in the row. BC's cells are CardSavesKeyOfOtherSpelling and
// CardFieldEditKeyOfOtherSpelling of "Write Collation Routes" (corpus PR 3114). A BC Rename (OnRename, new spelling) is
// not built. The case pair 'abc' / 'ABC' is not measured: it keeps main's answer.
table 79710 "FRC Resp"
{
    fields
    {
        field(1; K; Text[20]) { }
        field(2; F; Integer) { }
        field(3; G; Integer)
        {
            trigger OnValidate()
            begin
                if Mode = 'table-validate' then begin
                    Respell();
                    Modify();
                end;
                if Mode = 'table-assign' then
                    Respell();
            end;
        }
        field(4; Other; Text[20]) { }
        field(5; Mode; Text[20]) { }
        field(6; Triggers; Text[50]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    trigger OnModify()
    begin
        Triggers := CopyStr(Triggers + 'M', 1, 50);
    end;

    trigger OnRename()
    begin
        Triggers := CopyStr(Triggers + 'R', 1, 50);
    end;

    procedure Respell()
    begin
        K := Other;
        F := 2;
    end;
}

page 79710 "FRC Resp Card"
{
    PageType = Card;
    SourceTable = "FRC Resp";

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { }
            field(G; Rec.G)
            {
                trigger OnValidate()
                begin
                    case Rec.Mode of
                        'validate':
                            begin
                                Rec.Respell();
                                Rec.Modify();
                            end;
                        'validate-assign':
                            Rec.Respell();
                        'validate-saverec':
                            begin
                                Rec.Respell();
                                CurrPage.SaveRecord();
                            end;
                    end;
                end;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SaveIt)
            {
                trigger OnAction()
                begin
                    Rec.Respell();
                    CurrPage.SaveRecord();
                end;
            }
            action(ModifyIt)
            {
                trigger OnAction()
                begin
                    Rec.Respell();
                    Rec.Modify();
                end;
            }
            action(ModifyThenOther)
            {
                trigger OnAction()
                begin
                    Rec.Respell();
                    Rec.Modify();
                    RespellZulu();
                end;
            }
            action(SaveThenOther)
            {
                trigger OnAction()
                begin
                    Rec.Respell();
                    CurrPage.SaveRecord();
                    RespellZulu();
                end;
            }
            action(OtherThenSave)
            {
                trigger OnAction()
                begin
                    RespellZulu();
                    Rec.Respell();
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    local procedure RespellZulu()
    var
        O: Record "FRC Resp";
    begin
        O.Get('Zulu');
        O.K := 'Zulu ';
        O.Modify();
    end;

    trigger OnModifyRecord(): Boolean
    begin
        case Rec.Mode of
            'onmodify-false', 'onmodify-true':
                begin
                    Rec.Respell();
                    Rec.Modify();
                    exit(Rec.Mode = 'onmodify-true');
                end;
            'onmodify-assign':
                Rec.Respell();
        end;
        exit(true);
    end;
}

page 79711 "FRC Resp List"
{
    PageType = List;
    SourceTable = "FRC Resp";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(G; Rec.G) { }
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Mode = 'onmodify-assign' then
            Rec.Respell();
        exit(true);
    end;
}

codeunit 79710 "FRC Resp Lib"
{
    procedure Seed(var S: Record "FRC Resp"; K: Text; Respelled: Text; Mode: Text)
    begin
        S.DeleteAll();
        S.Init();
        S.K := 'Zulu';
        S.F := 7;
        S.Insert();
        S.Init();
        S.K := CopyStr(K, 1, 20);
        S.Other := CopyStr(Respelled, 1, 20);
        S.Mode := CopyStr(Mode, 1, 20);
        S.F := 1;
        S.Insert();
    end;

    procedure Edit(K: Text; Respelled: Text; Mode: Text; Want: Text)
    var
        S: Record "FRC Resp";
        Card: TestPage "FRC Resp Card";
    begin
        Seed(S, K, Respelled, Mode);
        Card.OpenEdit();
        Card.GoToRecord(S);
        case Mode of
            'saverecord':
                Card.SaveIt.Invoke();
            'actionmodify':
                Card.ModifyIt.Invoke();
            'actionmodify-other':
                Card.ModifyThenOther.Invoke();
            'saverecord-edit':
                begin
                    Card.SaveIt.Invoke();
                    Card.G.SetValue(5);
                end;
            else
                Card.G.SetValue(5);
        end;
        Card.Close();
        Check(S, Want);
    end;

    procedure Check(S: Record "FRC Resp"; Want: Text)
    var
        R: Record "FRC Resp";
        Got: Text;
    begin
        Got := '[gone]';
        if R.GetBySystemId(S.SystemId) then
            Got := R.K + '|' + Format(R.F) + R.Triggers;
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;
}

codeunit 79711 "FRC Resp Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRC Resp Lib";

    [Test]
    procedure BlanksFieldValidateAssign()
    begin
        Lib.Edit('AB', 'AB ', 'validate-assign', 'AB |2M');
    end;

    [Test]
    procedure OnModifyRecordExplicitFalse()
    begin
        Lib.Edit('Straße', 'Strasse', 'onmodify-false', 'Straße|2');
    end;

    [Test]
    procedure OnModifyRecordExplicitTrue()
    begin
        Lib.Edit('Straße', 'Strasse', 'onmodify-true', 'Straße|2M');
    end;

    [Test]
    procedure OnModifyRecordAssign()
    begin
        Lib.Edit('Straße', 'Strasse', 'onmodify-assign', 'Straße|2M');
    end;

    [Test]
    procedure SaveRecordInAction()
    begin
        Lib.Edit('Straße', 'Strasse', 'saverecord', 'Straße|2M');
    end;

    [Test]
    procedure ModifyInAction()
    begin
        Lib.Edit('Straße', 'Strasse', 'actionmodify', 'Straße|2');
    end;

    // After CurrPage.SaveRecord the control shows the new spelling, the row keeps the stored one and nothing is saved again.
    [Test]
    procedure SaveRecordInActionShowsNew()
    begin
        Shown('Straße', 'Strasse', 'saverecord', 'Strasse', 'Straße|2M');
        Shown('AB', 'AB ', 'saverecord', 'AB ', 'AB|2M');
    end;

    [Test]
    procedure SaveRecordThenOtherShowsNew()
    begin
        Shown('Straße', 'Strasse', 'saverecord-other', 'Strasse', 'Straße|2M');
        Shown('AB', 'AB ', 'saverecord-other', 'AB ', 'AB|2M');
    end;

    [Test]
    procedure OtherThenSaveRecordShowsNew()
    begin
        Shown('Straße', 'Strasse', 'other-saverecord', 'Strasse', 'Straße|2M');
        Shown('AB', 'AB ', 'other-saverecord', 'AB ', 'AB|2M');
    end;

    [Test]
    procedure ModifyInActionShowsStored()
    begin
        Shown('Straße', 'Strasse', 'actionmodify', 'Straße', 'Straße|2');
        Shown('AB', 'AB ', 'actionmodify', 'AB', 'AB|2');
    end;

    local procedure Shown(K: Text; Respelled: Text; Mode: Text; WantShown: Text; Want: Text)
    var
        S: Record "FRC Resp";
        Card: TestPage "FRC Resp Card";
        Got: Text;
    begin
        Lib.Seed(S, K, Respelled, Mode);
        Card.OpenEdit();
        Card.GoToRecord(S);
        case Mode of
            'saverecord':
                Card.SaveIt.Invoke();
            'saverecord-other':
                Card.SaveThenOther.Invoke();
            'other-saverecord':
                Card.OtherThenSave.Invoke();
            'actionmodify':
                Card.ModifyIt.Invoke();
        end;
        Got := Card.K.Value;
        Card.OK().Invoke();
        if Got <> WantShown then
            Error('%1 shows [%2], want [%3]', Mode, Got, WantShown);
        Lib.Check(S, Want);
    end;

    // The page's next save after CurrPage.SaveRecord leaves the stored key as it is.
    [Test]
    procedure SaveRecordThenEditKeepsStored()
    begin
        Lib.Edit('Straße', 'Strasse', 'saverecord-edit', 'Straße|2MM');
        Lib.Edit('AB', 'AB ', 'saverecord-edit', 'AB|2MM');
    end;

    // Another record keeps a spelling after Rec did: Rec still holds the stored one when the page saves again.
    [Test]
    procedure ModifyInActionThenOtherRecord()
    begin
        Lib.Edit('Straße', 'Strasse', 'actionmodify-other', 'Straße|2');
    end;

    [Test]
    procedure SaveRecordInFieldValidate()
    begin
        Lib.Edit('Straße', 'Strasse', 'validate-saverec', 'Straße|2M');
    end;

    [Test]
    procedure ListOnModifyRecordAssign()
    var
        S: Record "FRC Resp";
        List: TestPage "FRC Resp List";
    begin
        Lib.Seed(S, 'Straße', 'Strasse', 'onmodify-assign');
        List.OpenEdit();
        List.GoToRecord(S);
        List.G.SetValue(5);
        List.Close();
        Lib.Check(S, 'Straße|2M');
    end;

}

// The case pair alone: a refused test marks the tests after it in its codeunit.
codeunit 79717 "FRC Resp Case Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRC Resp Lib";

    [Test]
    procedure CaseFieldValidateModify()
    begin
        Lib.Edit('abc', 'ABC', 'validate', 'ABC|2M');
    end;

    [Test]
    procedure CaseOnModifyRecordAssign()
    begin
        Lib.Edit('abc', 'ABC', 'onmodify-assign', 'ABC|2M');
    end;

    [Test]
    procedure CaseSaveRecordInAction()
    begin
        Lib.Edit('abc', 'ABC', 'saverecord', 'ABC|2M');
    end;

    [Test]
    procedure CaseFieldValidateAssign()
    begin
        Lib.Edit('abc', 'ABC', 'validate-assign', 'ABC|2M');
    end;
}

codeunit 79712 "FRC Resp Field Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRC Resp Lib";

    [Test]
    procedure FieldValidateModify()
    begin
        Lib.Edit('Straße', 'Strasse', 'validate', 'Strasse|2R');
    end;
}

codeunit 79713 "FRC Resp Assign Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRC Resp Lib";

    [Test]
    procedure FieldValidateAssign()
    begin
        Lib.Edit('Straße', 'Strasse', 'validate-assign', 'Strasse|2R');
    end;
}

codeunit 79714 "FRC Resp Table Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRC Resp Lib";

    [Test]
    procedure TableValidateAssign()
    begin
        Lib.Edit('Straße', 'Strasse', 'table-assign', 'Strasse|2R');
    end;
}

codeunit 79715 "FRC Resp TableMod Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRC Resp Lib";

    [Test]
    procedure TableValidateModify()
    begin
        Lib.Edit('Straße', 'Strasse', 'table-validate', 'Strasse|2R');
    end;
}

codeunit 79716 "FRC Resp Temp Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A temporary variable carries the row version in BC: the Modify keeps 'Straße'.
    [Test]
    procedure TemporaryInsertThenAssign()
    var
        S: Record "FRC Resp";
        T: Record "FRC Resp" temporary;
        V: Record "FRC Resp";
        Lib: Codeunit "FRC Resp Lib";
    begin
        Lib.Seed(S, 'Straße', 'Strasse', '');
        S.Get('Straße');
        T := S;
        T.Insert();
        T.Get('Straße');
        V := T;
        V.Respell();
        V.Modify();
        Lib.Check(S, 'Straße|2');
    end;
}
