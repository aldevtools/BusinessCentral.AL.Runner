table 50110 "OVN Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[50]) { }
        field(3; Tag; Code[20]) { }
        field(4; Amount; Decimal) { }
        field(6; Data; Blob) { }
        field(5; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("OVN Item" where(Tag = field(Tag)));
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50111 "OVN Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Item: Record "OVN Item";
    begin
        Item.DeleteAll();
        Item.Init();
        Item."No." := 'A';
        Item.Description := 'First';
        Item.Tag := 'T1';
        Item.Amount := 5;
        Item.Insert();
        Item."No." := 'C';
        Item.Insert();
        Item."No." := 'E';
        Item.Tag := '';
        Item.Insert();
    end;

    local procedure DoNothing(var V: Text[50])
    begin
    end;

    local procedure Six(var Item: Record "OVN Item"): Text
    begin
        exit('no=' + Format(Item.AreFieldsLoaded(Item."No.")) + ' desc=' + Format(Item.AreFieldsLoaded(Item.Description)) +
            ' tag=' + Format(Item.AreFieldsLoaded(Item.Tag)) + ' amt=' + Format(Item.AreFieldsLoaded(Item.Amount)) +
            ' sysid=' + Format(Item.AreFieldsLoaded(Item.SystemId)) + ' cnt=' + Format(Item.AreFieldsLoaded(Item.Cnt)));
    end;

    local procedure RSix(var RR: RecordRef): Text
    begin
        exit('1=' + Format(RR.AreFieldsLoaded(1)) + ' 2=' + Format(RR.AreFieldsLoaded(2)) + ' 3=' + Format(RR.AreFieldsLoaded(3)) +
            ' 4=' + Format(RR.AreFieldsLoaded(4)) + ' 5=' + Format(RR.AreFieldsLoaded(5)));
    end;

    local procedure WriteDesc(var Item: Record "OVN Item"; V: Text)
    begin
        Item.Description := CopyStr(V, 1, 50);
    end;

    local procedure WriteRef(var RR: RecordRef; V: Text)
    var
        F: FieldRef;
    begin
        F := RR.Field(2);
        F.Value := V;
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1', Got);
    end;

    [Test]
    procedure FieldRefValueDefault()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(2);
        F.Value := '';
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure GetTableOnly()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=No 2=No 3=No 4=No 5=No] settable[no=No desc=No tag=No amt=No sysid=No cnt=No]');
    end;

    [Test]
    procedure RecordRefInitOnly()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        RR.Init();
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=No 2=No 3=No 4=No 5=No] settable[no=No desc=No tag=No amt=No sysid=No cnt=No]');
    end;

    [Test]
    procedure AssignOtherFresh()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item := Other;
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure CopyOfNoAssign()
    var
        Item: Record "OVN Item";
        Fresh: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        DoNothing(Item.Description);
        Fresh := Item;
        Check(StrSubstNo('%1 copy[%2]', Six(Item), Six(Fresh)), 'no=No desc=No tag=No amt=No sysid=No cnt=No copy[no=No desc=No tag=No amt=No sysid=No cnt=No]');
    end;

    [Test]
    procedure TempDefaultInsertModify()
    var
        Item: Record "OVN Item" temporary;
    begin
        Item.Insert();
        Item.Modify();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure AssignOtherValues()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Other."No." := 'B';
        Item := Other;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure AssignOtherFetched()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Other.Get('C');
        Item := Other;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure AssignOtherPartial()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Other.SetLoadFields(Tag);
        Other.Get('C');
        Item := Other;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=No tag=Yes amt=No sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure SetRangeOnly()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.SetRange(Tag, 'T1');
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure RecValidateDefault()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Validate(Tag, '');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure FieldRefValidateDefault()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(3);
        F.Validate('');
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure TransferFieldsFresh()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.TransferFields(Other);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure RecordRefInitAssign()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        RR.Init();
        F := RR.Field(2);
        F.Value := '';
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure CalcFieldsBlob()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.CalcFields(Data);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure SetAutoCalcFieldsOnly()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.SetAutoCalcFields(Cnt);
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure NeverFetched_FieldRefDefault()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
    begin
        RR.GetTable(Item);
        F := RR.Field(2);
        F.Value := '';
        Check(StrSubstNo('%1', RSix(RR)), '1=Yes 2=Yes 3=Yes 4=Yes 5=Yes');
    end;

    [Test]
    procedure NeverFetched_CalcFields()
    var
        Item: Record "OVN Item";
    begin
        Item.CalcFields(Cnt);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure SetPositionBlank()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.SetPosition('No.=CONST()');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure FailedModify()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Modify() then;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure FailedGet()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        if Item.Get('ZZZ') then;
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure DefaultAssignThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Description := '';
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure CalcFieldsThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.CalcFields(Cnt);
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_Nothing()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure NeverFetched_TransferFieldsFresh()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.TransferFields(Other);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_CalcFieldsBlob()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.CalcFields(Data);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_CalcSums()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.CalcSums(Amount);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_SetPositionBlank()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.SetPosition('No.=CONST()');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_FailedModify()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        if Item.Modify() then;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_FieldRefValidateDefault()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
    begin
        Seed();
        RR.GetTable(Item);
        F := RR.Field(3);
        F.Validate('');
        RR.SetTable(Item);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_FieldRefCalcField()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
    begin
        Seed();
        RR.GetTable(Item);
        F := RR.Field(5);
        F.CalcField();
        RR.SetTable(Item);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_FieldRefDefaultSetTable()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
    begin
        Seed();
        RR.GetTable(Item);
        F := RR.Field(2);
        F.Value := '';
        RR.SetTable(Item);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_FieldRefDefaultThenInit()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
    begin
        Seed();
        RR.GetTable(Item);
        F := RR.Field(2);
        F.Value := '';
        RR.SetTable(Item);
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_CalcFieldsThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.CalcFields(Cnt);
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_CalcFieldsThenCopy()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.CalcFields(Cnt);
        Other := Item;
        Item := Other;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_ClearAfterCalcFields()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.CalcFields(Cnt);
        Clear(Item);
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure NeverFetched_AssignThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Description := 'x';
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_AssignDefaultThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Description := '';
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_ValidateThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Validate(Description, 'x');
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_AssignKeyThenInit()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item."No." := 'B';
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure NeverFetched_InitThenNothing()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Init();
        Check(StrSubstNo('%1', Six(Item)), 'no=No desc=No tag=No amt=No sysid=No cnt=No');
    end;

    [Test]
    procedure FieldRefValue()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(2);
        F.Value := 'x';
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure FieldRefValue_Partial()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.SetLoadFields(Description);
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(2);
        F.Value := 'x';
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure FieldRefValidate()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(3);
        F.Validate('Z');
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure FieldRefValueKey()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(1);
        F.Value := 'B';
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure RecordRefVarParam()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        WriteRef(RR, 'x');
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure RecValidate()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Validate(Tag, 'Z');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure VarParam()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        WriteDesc(Item, 'x');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure TransferFieldsFetched()
    var
        Item: Record "OVN Item";
        Other: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Other.Get('C');
        Item.TransferFields(Other);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure CalcFieldsOnly()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.CalcFields(Cnt);
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure AssignFlowField()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Cnt := 7;
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure InsertOnly()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.Insert();
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure CalcFieldsNonZero()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.CalcFields(Cnt);
        Check(StrSubstNo('%1 value=%2', Six(Item), Item.Cnt), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes value=1');
    end;

    [Test]
    procedure CalcFieldsNonZero_Partial()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.SetLoadFields(Description);
        Item.Get('A');
        Clear(Item);
        Item.CalcFields(Cnt);
        Check(StrSubstNo('%1 value=%2', Six(Item), Item.Cnt), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes value=1');
    end;

    [Test]
    procedure CalcSums()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.CalcSums(Amount);
        Check(StrSubstNo('%1 value=%2', Six(Item), Item.Amount), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes value=15');
    end;

    [Test]
    procedure RecordRefCalcField()
    var
        Item: Record "OVN Item";
        RR: RecordRef;
        F: FieldRef;
        Before: Text;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        RR.GetTable(Item);
        Before := RSix(RR);
        F := RR.Field(5);
        F.CalcField();
        Before := 'before[' + Before + '] rr[' + RSix(RR) + ']';
        RR.SetTable(Item);
        Check(StrSubstNo('%1 settable[%2]', Before, Six(Item)), 'before[1=No 2=No 3=No 4=No 5=No] rr[1=Yes 2=Yes 3=Yes 4=Yes 5=Yes] settable[no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes]');
    end;

    [Test]
    procedure SetPosition()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        Item.SetPosition('No.=CONST(B)');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

    [Test]
    procedure SetPosition_Partial()
    var
        Item: Record "OVN Item";
    begin
        Seed();
        Item.SetLoadFields(Description);
        Item.Get('A');
        Clear(Item);
        Item.SetPosition('No.=CONST(B)');
        Check(StrSubstNo('%1', Six(Item)), 'no=Yes desc=Yes tag=Yes amt=Yes sysid=Yes cnt=Yes');
    end;

}
