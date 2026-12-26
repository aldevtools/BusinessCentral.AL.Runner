codeunit 50110 "XN Tests"
{
    Subtype = Test;

    // A procedure of a test codeunit as a step between the trigger and the table procedure.
    procedure ReadRow(var Row: Record "XN Row"; Tag: Text) begin Row.Read(Tag); end;

    // One Validate; the code between its trigger and the procedure.
    [Test] procedure Validate_ThroughSingleInstanceCodeunit() begin ValidateName('single', 'N=a/1;'); end;
    [Test] procedure Validate_ThroughTestCodeunit() begin ValidateName('test codeunit', 'N=a/1;'); end;
    [Test] procedure Validate_ThroughInterface() begin ValidateName('interface', 'N=a/1;'); end;
    [Test] procedure Validate_ThroughCodeunitRun() begin ValidateName('run', 'run=a/1;'); end;
    [Test] procedure Validate_ByValueCopyIsAnotherVariable() begin ValidateName('copy', 'N=/0;'); end;
    [Test] procedure Validate_ProcedureAssignsXRec() begin ValidateName('assign', 'N=w/1;'); end;
    [Test] procedure Validate_InsertOfAnotherRecord() begin ValidateName('other', 'I=o/0;N=a/1;'); end;

    // Two operations on the variable, the inner one nested by a codeunit (Insert, Delete, Rename and the three Validates: BC 28.5).
    [Test] procedure Nested_Validate() begin ValidateName('qty', 'Q=b/1;N=a/1;'); end;
    [Test] procedure Nested_ValidateByOtherVariable() begin ValidateName('other variable', 'Q=b/1;N=a/1;'); end;
    [Test] procedure Nested_Modify() begin ValidateName('modify', 'M=b/1;N=a/1;'); end;
    [Test] procedure Nested_Delete() begin ValidateName('delete', 'D=b/1;'); end;
    [Test] procedure Nested_Rename() begin ValidateName('rename', 'R=b/1;'); end;
    [Test] procedure Nested_ThreeValidates() begin ValidateName('three', 'T=b/7;N=a/1;'); end;

    [Test]
    procedure Nested_Insert()
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
    begin
        Log.Start('insert');
        Row."No." := 'N';
        Row.Validate(Name, 'b');
        Check('I=b/0;');
    end;

    [Test]
    procedure Nested_ValidateByAnExtensionField()
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
    begin
        Store(Row);
        Log.Start('extension field');
        Row.Validate("Ext Qty", 3);
        Check('Q=a/1;');
    end;

    // One write statement; the code between its trigger and the procedure.
    [Test] procedure Modify_Direct() begin ModifyRow('write', 'M=b/1;'); end;
    [Test] procedure Modify_ThroughSingleInstanceCodeunit() begin ModifyRow('write single', 'M=b/1;'); end;
    [Test] procedure Modify_ThroughTestCodeunit() begin ModifyRow('write test codeunit', 'M=b/1;'); end;
    [Test] procedure Modify_ThroughInterface() begin ModifyRow('write interface', 'M=b/1;'); end;
    [Test] procedure Modify_ThroughCodeunitRun() begin ModifyRow('write run', 'run=b/1;'); end;
    [Test] procedure Modify_ByValueCopyIsAnotherVariable() begin ModifyRow('write copy', 'M=/0;'); end;

    [Test]
    procedure Rename_Direct()
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
    begin
        Store(Row);
        Log.Start('write');
        Row.Rename('R');
        Check('R=a/1;');
    end;

    // The Validate of another caller than Record.Validate.
    [Test]
    procedure Validate_FromFieldRef()
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
        Ref: RecordRef;
        NameRef: FieldRef;
    begin
        Store(Row);
        Log.Start('interface');
        Ref.GetTable(Row);
        NameRef := Ref.Field(Row.FieldNo(Name));
        NameRef.Validate('b');
        Check('N=a/1;');
    end;

    [Test]
    procedure Validate_FromTestPage()
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
        Card: TestPage "XN Card";
    begin
        Store(Row);
        Card.OpenEdit();
        Card.GoToRecord(Row);
        Log.Start('interface');
        Card.Name.SetValue('b');
        Check('N=a/1;');
        Log.Start('');
        Card.Close();
    end;

    local procedure ValidateName(Mode: Text; Expected: Text)
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
    begin
        Store(Row);
        Log.Start(Mode);
        Row.Validate(Name, 'b');
        Check(Expected);
    end;

    local procedure ModifyRow(Mode: Text; Expected: Text)
    var
        Row: Record "XN Row";
        Log: Codeunit "XN Log";
    begin
        Store(Row);
        Log.Start(Mode);
        Row.Name := 'b';
        Row.Modify(true);
        Check(Expected);
    end;

    local procedure Store(var Row: Record "XN Row")
    var
        Log: Codeunit "XN Log";
    begin
        Log.Start('');
        Row.DeleteAll();
        Row."No." := 'A';
        Row.Name := 'a';
        Row.Qty := 1;
        Row.Insert();
        Row.Get('A');
    end;

    local procedure Check(Expected: Text)
    var
        Log: Codeunit "XN Log";
        Got: Text;
    begin
        Got := Log.Get();
        Log.Start('');
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}
