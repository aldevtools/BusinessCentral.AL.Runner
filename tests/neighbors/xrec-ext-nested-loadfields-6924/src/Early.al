// Early paths of Delete and Modify that run triggers and events before the operation's ordinary code (a Delete through a stale
// own-insert buffer, a Modify of a buffer its own rolled-back write left). A table extension that declares only OnInsert makes the
// nested Insert(true) reach the gate; the table's own OnDelete and OnModify run the nested statement.
table 52410 "NNL Early"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; Q; Integer) { }
        field(3; Other; Code[10])
        {
            trigger OnValidate()
            begin
                Error('other is not allowed');
            end;
        }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }

    trigger OnDelete()
    var
        Early: Codeunit "NNL Early Act";
    begin
        Early.Run('ED');
    end;

    trigger OnModify()
    var
        Early: Codeunit "NNL Early Act";
    begin
        Early.Run('EM');
    end;
}

tableextension 52411 "NNL Early Ext" extends "NNL Early"
{
    trigger OnInsert()
    var
        Log: Codeunit "NNL Log";
        R: Record "NNL Row";
        X: Record "NNL Row";
    begin
        R.K := Rec.K;
        X.K := xRec.K;
        Log.Add('Early.OnInsert', R, X);
    end;
}

codeunit 52412 "NNL Early Act"
{
    SingleInstance = true;

    var
        ArmedWhere: Text;

    procedure Arm(Where: Text)
    begin
        ArmedWhere := Where;
    end;

    procedure Run(Where: Text)
    var
        N: Record "NNL Early";
    begin
        if ArmedWhere <> Where then
            exit;
        ArmedWhere := '';
        N.Init();
        N.K := 'IN';
        N.Insert(true);
    end;

    procedure Post(K: Code[20])
    var
        E: Record "NNL Early";
    begin
        E.Get(K);
        E.Q := E.Q - 10;
        E.Modify(false);
        Commit();
    end;
}

// Both Modify events must have a subscriber for the rolled-back Modify path to run the table's OnModify.
codeunit 52413 "NNL Early Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NNL Early", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NNL Early")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"NNL Early", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NNL Early")
    begin
    end;
}

codeunit 52414 "NNL Early Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Act: Codeunit "NNL Early Act";

    local procedure Seed(var E: Record "NNL Early")
    begin
        E.DeleteAll(false);
        E.Init();
        E.K := 'A';
        E.Q := 100;
        E.Insert(false);
        Commit();
    end;

    // A Delete through a buffer that is stale after two commits runs OnDelete before it raises (corpus:"LT Y32 Stale Delete");
    // the nested Insert(true) of the same table in that OnDelete is no measured cell: main's answer.
    [Test]
    procedure Keep_EarlyStaleDelete_NestedInsert()
    var
        E: Record "NNL Early";
    begin
        Seed(E);
        Act.Post('A');
        Act.Arm('ED');
        asserterror E.Delete(true);
    end;

    // A Modify of a buffer its own rolled-back write left runs OnModify (corpus:"LT MRB Modify After Rollback"); the nested
    // Insert(true) in it is no measured cell: main's answer.
    [Test]
    procedure Keep_EarlyRolledBackModify_NestedInsert()
    var
        E: Record "NNL Early";
    begin
        Seed(E);
        E.Q := 1;
        E.Modify(true);
        asserterror E.Validate(Other, 'X');
        Act.Arm('EM');
        E.Q := 1;
        E.Modify(true);
    end;
}
