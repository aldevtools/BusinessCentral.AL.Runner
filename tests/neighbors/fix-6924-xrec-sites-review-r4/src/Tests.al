codeunit 56408 "NR4 Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NR4 Help";
        Log: Codeunit "NR4 Log";

    local procedure ValidateFieldRef(var R: Record "NR4 Row"; FieldNo: Integer; Value: Text)
    var
        RR: RecordRef;
    begin
        RR.GetTable(R);
        RR.Field(FieldNo).Validate(Value);
        RR.SetTable(R);
    end;

    // SingleInstance subscriber on a table extension field with its own trigger: measured after Insert only
    // (XRecRouteMatrixValidateEvent.al:856).
    [Test]
    procedure Refused_ExtTrigSingle_AfterGet()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        Clear(R);
        R.Get('A');
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Trig", 't1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtTrigSingle_AfterRename()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Trig", 't1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtTrigSingle_Temporary()
    var
        T: Record "NR4 Row" temporary;
    begin
        T.Init();
        T."Code" := 'B';
        T.Insert();
        T.Name := 'mid';
        Log.Reset('');
        T.Validate("Ext Trig", 't1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_ExtTrigSingle_FieldRef()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        ValidateFieldRef(R, R.FieldNo("Ext Trig"), 't1');
        H.Expect('unmeasured');
    end;

    // (var Rec) alone on each of the three kinds the new assumptions serve.
    [Test]
    procedure Refused_RecOnly_ExtPlain()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain Rec", 'e1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_RecOnly_ExtTrig()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Trig Rec", 't1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_RecOnly_BasePlain()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Plain Rec", 'p1');
        H.Expect('unmeasured');
    end;

    // Three Renames after the Insert: one and two are measured (:675, :714).
    [Test]
    procedure Refused_Database_ThreeRenames()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Rename('B');
        R.Rename('C');
        R.Rename('D');
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
        H.Expect('unmeasured');
    end;

    // A Modify after the Insert is measured once (:490); a second Modify is not.
    [Test]
    procedure Refused_Database_TwoModifies_AfterModifySubscriber()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        R.Name := 'm1';
        R.Modify();
        R.Name := 'm2';
        Log.Reset('modify-ext-plain');
        R.Modify();
        H.Expect('unmeasured');
    end;

    // Another variable's Modify or Delete of the table after the Insert.
    [Test]
    procedure Refused_Database_OtherVariableModify()
    var
        R: Record "NR4 Row";
        Other: Record "NR4 Row";
    begin
        H.Stored(R);
        Other.Get('A');
        Other.Name := 'other';
        Other.Modify();
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_Database_OtherVariableDelete()
    var
        R: Record "NR4 Row";
        Other: Record "NR4 Row";
    begin
        H.Stored(R);
        Other.Get('A');
        Other.Delete();
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
        H.Expect('unmeasured');
    end;

    // A write of a temporary record that failed (answered false) is no cell's.
    [Test]
    procedure Refused_Temporary_FailedModify()
    var
        T: Record "NR4 Row" temporary;
    begin
        T.Init();
        T."Code" := 'B';
        T.Insert();
        T."Code" := 'B2';
        if T.Modify() then;
        T."Code" := 'B';
        T.Name := 'mid';
        Log.Reset('');
        T.Validate("Ext Plain", 'e1');
        H.Expect('unmeasured');
    end;

    [Test]
    procedure Refused_Temporary_FailedRename()
    var
        T: Record "NR4 Row" temporary;
    begin
        T.Init();
        T."Code" := 'B';
        T.Insert();
        T."Code" := 'C';
        T.Insert();
        asserterror T.Rename('B');
        T.Name := 'mid';
        Log.Reset('');
        T.Validate("Ext Plain", 'e1');
        H.Expect('unmeasured');
    end;

    // Control: a Validate of a field no subscriber listens to runs on main and on the head alike.
    [Test]
    procedure Control_NoSubscriber()
    var
        R: Record "NR4 Row";
    begin
        H.Stored(R);
        Log.Reset('');
        R.Validate(Name, 'x');
        H.Expect('');
    end;

    // Rename of a row of a table that relates to itself: the rewritten rows are rows of the same table, so the chain
    // of its own writes is broken and no cell measures it.
    [Test]
    procedure Refused_SelfRelated_AfterRename()
    var
        S: Record "NR4 Self";
    begin
        S.DeleteAll();
        S."Code" := 'A';
        S.Insert();
        S.Init();
        S."Code" := 'B';
        S.Parent := 'A';
        S.Insert();
        S.Get('A');
        S.Rename('Z');
        S.Name := 'mid';
        Log.Reset('');
        S.Validate(Plain, 'p1');
        H.Expect('unmeasured');
    end;
}
