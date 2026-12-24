codeunit 50110 "Obs Company Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "Obs Log";

    local procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        if Company.FindFirst() then
            exit(Company.Name);
        Company.Reset();
        Company.Init();
        Company.Name := 'OBSCO';
        Company.Insert();
        exit(Company.Name);
    end;

    // Session company: 1 S1 10, 2 S2 20. Other company: 1 O1 100, 2 O2 200, 3 O3 300.
    local procedure Seed()
    var
        Row: Record "Obs Row";
    begin
        Row.DeleteAll();
        AddRow(Row, 1, 'S1', 10);
        AddRow(Row, 2, 'S2', 20);
        Clear(Row);
        Row.ChangeCompany(OtherCompany());
        Row.DeleteAll();
        AddRow(Row, 1, 'O1', 100);
        AddRow(Row, 2, 'O2', 200);
        AddRow(Row, 3, 'O3', 300);
        Commit();
        Log.Reset();
    end;

    local procedure AddRow(var Row: Record "Obs Row"; Id: Integer; Name: Text[20]; Amount: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Name := Name;
        Row.Amount := Amount;
        Row.Insert();
    end;

    local procedure Caller(var Row: Record "Obs Row")
    begin
        Seed();
        Row.ChangeCompany(OtherCompany());
        Row.Get(1);
    end;

    local procedure Rows(): Text
    begin
        exit('S{' + RowsOf(CompanyName()) + '} O{' + RowsOf(OtherCompany()) + '}');
    end;

    local procedure RowsOf(Company: Text): Text
    var
        Row: Record "Obs Row";
        Result: Text;
    begin
        Row.ChangeCompany(Company);
        if Row.FindSet() then
            repeat
                Result += Format(Row.Id) + ':' + Format(Row.Amount) + ' ';
            until Row.Next() = 0;
        exit(Result);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got <%1> want <%2>', Actual, Expected);
    end;

    [Test]
    procedure Route_LocalProcedure()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(LocalCopy(Row), 'S S1');
    end;

    [Test]
    procedure Route_CodeunitProcedure()
    var
        Row: Record "Obs Row";
        Callee: Codeunit "Obs Callee";
    begin
        Caller(Row);
        Check(Callee.Describe(Row), 'S S1');
    end;

    [Test]
    procedure Route_InterfaceMethod()
    var
        Row: Record "Obs Row";
        Callee: Codeunit "Obs Callee";
        I: Interface "Obs IDescribe";
    begin
        Caller(Row);
        I := Callee;
        Check(I.Describe(Row), 'S S1');
    end;

    [Test]
    procedure Route_TableProcedure()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(Row.Describe(Row), 'S S1');
    end;

    [Test]
    procedure Route_PageProcedure()
    var
        Row: Record "Obs Row";
        P: Page "Obs Page";
    begin
        Caller(Row);
        Check(P.Describe(Row), 'S S1');
    end;

    [Test]
    procedure Route_ReportProcedure()
    var
        Row: Record "Obs Row";
        R: Report "Obs Report";
    begin
        Caller(Row);
        Check(R.Describe(Row), 'S S1');
    end;

    [Test]
    procedure Route_TryFunction()
    var
        Row: Record "Obs Row";
        Result: Text;
    begin
        Caller(Row);
        if not TryDescribe(Row, Result) then
            Result := 'error ' + GetLastErrorText();
        Check(Result, 'S S1');
    end;

    [Test]
    procedure Route_Array()
    var
        Row: array[2] of Record "Obs Row";
    begin
        Caller(Row[1]);
        Check(FromArray(Row), 'S S1');
    end;

    [Test]
    procedure Route_VariantParameter()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(FromVariant(Row), 'ref=S rec=S S1');
    end;

    [Test]
    procedure Route_VariantAssignment()
    var
        Row: Record "Obs Row";
        Back: Record "Obs Row";
        V: Variant;
        RecRef: RecordRef;
    begin
        Caller(Row);
        V := Row;
        RecRef.GetTable(V);
        Back := V;
        Check('ref=' + Log.Co(RecRef.CurrentCompany()) + ' rec=' + Log.Describe(Back), 'ref=S rec=S S1');
    end;

    [Test]
    procedure Route_Assignment()
    var
        Row: Record "Obs Row";
        Back: Record "Obs Row";
    begin
        Caller(Row);
        Back := Row;
        Check(Log.Describe(Back), 'S S1');
    end;

    [Test]
    procedure Route_Copy()
    var
        Row: Record "Obs Row";
        Back: Record "Obs Row";
    begin
        Caller(Row);
        Back.Copy(Row);
        Check(Log.Describe(Back), 'S S1');
    end;

    [Test]
    procedure Route_FunctionResult()
    var
        Back: Record "Obs Row";
    begin
        Seed();
        Back := OtherRow();
        Check(Log.Describe(Back), 'S S1');
    end;

    [Test]
    procedure Route_CodeunitRun()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Codeunit.Run(Codeunit::"Obs Runner", Row);
        Check(Log.Take() + ' after=' + Log.Co(Row.CurrentCompany()), '[O O1] after=O');
    end;

    [Test]
    procedure Temp_StoredToTemporaryParameter()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(TempParam(Row), 'S 1 O1');
    end;

    [Test]
    procedure Temp_TemporaryToTemporaryParameter()
    var
        Row: Record "Obs Row" temporary;
    begin
        Seed();
        Row.ChangeCompany(OtherCompany());
        Row.Id := 9;
        Row.Name := 'T9';
        Row.Insert();
        Check(TempParam(Row), 'S 1 T9');
    end;

    [Test]
    procedure Temp_TemporaryToStoredParameter()
    var
        Row: Record "Obs Row" temporary;
    begin
        Seed();
        Row.ChangeCompany(OtherCompany());
        Row.Id := 9;
        Row.Name := 'T9';
        Row.Insert();
        Check(LocalCopy(Row), 'S S1');
    end;

    [Test]
    procedure State_Filters()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Row.SetRange(Id, 1, 3);
        Check(CountOf(Row), 'S n=2 last=S2');
    end;

    [Test]
    procedure State_Marks()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Check(CountOf(Row), 'S n=2 last=S2');
    end;

    [Test]
    procedure State_LoadFields()
    var
        Row: Record "Obs Row";
    begin
        Seed();
        Row.ChangeCompany(OtherCompany());
        Row.SetLoadFields(Name);
        Row.Get(1);
        Check(Loaded(Row), 'S name=O1 loaded=Yes amount=0 name=O1');
    end;

    [Test]
    procedure Write_GetThenModify()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        GetThenModify(Row);
        Check(Log.Take() + ' ' + Rows(), '[trigger rec=S xrec=S xname=S1 xamount=11] S{1:11 2:20 } O{1:100 2:200 3:300 }');
    end;

    [Test]
    procedure Write_ModifyWithoutGet()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        ClearLastError();
        asserterror
        begin
            ModifyOnly(Row);
            Commit();
            Error('no error');
        end;
        Check(GetLastErrorText() + ' | ' + Log.Take() + ' ' + Rows(), 'no error | [trigger rec=S xrec=S xname=O1 xamount=101] S{1:101 2:20 } O{1:100 2:200 3:300 }');
    end;

    [Test]
    procedure Write_DeleteWithoutGet()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        ClearLastError();
        asserterror
        begin
            DeleteOnly(Row);
            Commit();
            Error('no error');
        end;
        Check(GetLastErrorText() + ' | ' + Rows(), 'no error | S{2:20 } O{1:100 2:200 3:300 }');
    end;

    [Test]
    procedure Write_Insert()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        InsertNine(Row);
        Check(Rows(), 'S{1:10 2:20 9:100 } O{1:100 2:200 3:300 }');
    end;

    [Test]
    procedure Write_ModifyAll()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        SetAll(Row);
        Check(Rows(), 'S{1:7 2:7 } O{1:100 2:200 3:300 }');
    end;

    [Test]
    procedure Control_SessionCaller_Modify()
    var
        Row: Record "Obs Row";
    begin
        Seed();
        Row.ChangeCompany(CompanyName());
        Row.Get(1);
        ModifyOnly(Row);
        Check(Log.Take() + ' ' + Rows(), '[trigger rec=S xrec=S xname=S1 xamount=11] S{1:11 2:20 } O{1:100 2:200 3:300 }');
    end;

    [Test]
    procedure Control_RecordRefParameter()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(FromRef(Row), 'O');
    end;

    [Test]
    procedure Control_VarParameter()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(ByVar(Row), 'O O1');
    end;

    [Test]
    procedure State_MarkedOnlyFlag()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Check(MarksOf(Row), 'S markedOnly=No marked2=No after=Yes,Yes');
    end;

    [Test]
    procedure State_SessionCaller_Marks()
    var
        Row: Record "Obs Row";
    begin
        Seed();
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Check(MarksOf(Row), 'S markedOnly=No marked2=No after=Yes,Yes');
    end;

    [Test]
    procedure State_FiltersNarrow()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Row.SetRange(Id, 2, 3);
        Row.Ascending(false);
        Check(ViewOf(Row), 'S filters= n=2 asc=Yes');
    end;

    [Test]
    procedure State_LoadFieldsText()
    var
        Row: Record "Obs Row";
    begin
        Seed();
        Row.ChangeCompany(OtherCompany());
        Row.SetLoadFields(Amount);
        Row.Get(1);
        Check(LoadedName(Row) + ' caller=' + Format(Row.AreFieldsLoaded(Name)), 'S loaded=Yes name= amount=100 caller=No');
    end;

    [Test]
    procedure State_LoadFields_SessionCaller()
    var
        Row: Record "Obs Row";
    begin
        Seed();
        Row.SetLoadFields(Name);
        Row.Get(1);
        Check(Loaded(Row), 'S name=S1 loaded=No amount=10 name=S1');
    end;

    local procedure MarksOf(Copy: Record "Obs Row"): Text
    var
        Result: Text;
    begin
        Result := Log.Co(Copy.CurrentCompany()) + ' markedOnly=' + Format(Copy.MarkedOnly());
        Copy.Get(2);
        Result += ' marked2=' + Format(Copy.Mark());
        Copy.Mark(true);
        Copy.MarkedOnly(true);
        exit(Result + ' after=' + Format(Copy.Mark()) + ',' + Format(Copy.Count() = 1));
    end;

    local procedure ViewOf(Copy: Record "Obs Row"): Text
    begin
        exit(Log.Co(Copy.CurrentCompany()) + ' filters=' + Copy.GetFilters() + ' n=' + Format(Copy.Count()) + ' asc=' + Format(Copy.Ascending()));
    end;

    local procedure LoadedName(Copy: Record "Obs Row"): Text
    var
        Result: Text;
    begin
        Result := Log.Co(Copy.CurrentCompany()) + ' loaded=' + Format(Copy.AreFieldsLoaded(Name));
        exit(Result + ' name=' + Copy.Name + ' amount=' + Format(Copy.Amount));
    end;

    local procedure LocalCopy(Copy: Record "Obs Row"): Text
    begin
        exit(Log.Describe(Copy));
    end;

    local procedure ByVar(var Copy: Record "Obs Row"): Text
    begin
        exit(Log.Describe(Copy));
    end;

    local procedure FromRef(RecRef: RecordRef): Text
    begin
        exit(Log.Co(RecRef.CurrentCompany()));
    end;

    [TryFunction]
    local procedure TryDescribe(Copy: Record "Obs Row"; var Result: Text)
    begin
        Result := Log.Describe(Copy);
    end;

    local procedure FromArray(Copy: array[2] of Record "Obs Row"): Text
    begin
        exit(Log.Describe(Copy[1]));
    end;

    local procedure FromVariant(V: Variant): Text
    var
        RecRef: RecordRef;
        Back: Record "Obs Row";
    begin
        RecRef.GetTable(V);
        Back := V;
        exit('ref=' + Log.Co(RecRef.CurrentCompany()) + ' rec=' + Log.Describe(Back));
    end;

    local procedure OtherRow(): Record "Obs Row"
    var
        Row: Record "Obs Row";
    begin
        Row.ChangeCompany(OtherCompany());
        Row.Get(1);
        exit(Row);
    end;

    local procedure TempParam(Copy: Record "Obs Row" temporary): Text
    var
        Company: Text;
    begin
        Company := Log.Co(Copy.CurrentCompany());
        if Copy.IsEmpty() then
            Copy.Insert();
        exit(Company + ' ' + Format(Copy.Count()) + ' ' + Copy.Name);
    end;

    local procedure CountOf(Copy: Record "Obs Row"): Text
    var
        Result: Text;
    begin
        Result := Log.Co(Copy.CurrentCompany()) + ' n=' + Format(Copy.Count());
        if Copy.FindLast() then
            Result += ' last=' + Copy.Name;
        exit(Result);
    end;

    local procedure Loaded(Copy: Record "Obs Row"): Text
    var
        Result: Text;
    begin
        Result := Log.Co(Copy.CurrentCompany()) + ' name=' + Copy.Name + ' loaded=' + Format(Copy.AreFieldsLoaded(Amount));
        Result += ' amount=' + Format(Copy.Amount);
        exit(Result + ' name=' + Copy.Name);
    end;

    local procedure GetThenModify(Copy: Record "Obs Row")
    begin
        Copy.Get(Copy.Id);
        Copy.Amount += 1;
        Copy.Modify(true);
    end;

    local procedure ModifyOnly(Copy: Record "Obs Row")
    begin
        Copy.Amount += 1;
        Copy.Modify(true);
    end;

    local procedure DeleteOnly(Copy: Record "Obs Row")
    begin
        Copy.Delete(true);
    end;

    local procedure InsertNine(Copy: Record "Obs Row")
    begin
        Copy.Id := 9;
        Copy.Insert(true);
    end;

    local procedure SetAll(Copy: Record "Obs Row")
    begin
        Copy.Reset();
        Copy.ModifyAll(Amount, 7);
    end;

    // Only field reads of the copy: the answer does not depend on the company, so the pass stays clean.
    [Test]
    procedure Use_FieldsOnly()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(FieldsOnly(Row), '1 O1 100');
    end;

    [Test]
    procedure Use_FieldsOnly_TemporaryParameter()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(TempFields(Row), '1 O1 100');
    end;

    // The company is used by the copy or by a copy made from it.
    [Test]
    procedure Use_HandedOnThenRead()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(HandOn(Row), 'S');
    end;

    [Test]
    procedure Use_CopyOfTheCopy()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(CopiedCount(Row), '2');
    end;

    [Test]
    procedure Use_RecordRefGetTableOfTheCopy()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        Check(RefCount(Row), '2');
    end;

    [Test]
    [HandlerFunctions('ObsPageHandler')]
    procedure Use_PageRunModalOfTheCopy()
    var
        Row: Record "Obs Row";
    begin
        Caller(Row);
        RunPage(Row);
        Check(Log.Take(), '[S1]');
    end;

    // A RecordRef opened in the other company, then SetTable, with no AL ChangeCompany: what main answers (no BC reading).
    [Test]
    procedure Platform_PlacedByRecordRefOpen()
    var
        Row: Record "Obs Row";
        RecRef: RecordRef;
    begin
        Seed();
        RecRef.Open(Database::"Obs Row", false, OtherCompany());
        RecRef.FindFirst();
        RecRef.SetTable(Row);
        Check(Log.Describe(Row), 'S S1');
        Check(LocalCopy(Row), 'S S1');
    end;

    local procedure FieldsOnly(Copy: Record "Obs Row"): Text
    begin
        exit(Format(Copy.Id) + ' ' + Copy.Name + ' ' + Format(Copy.Amount));
    end;

    local procedure TempFields(Copy: Record "Obs Row" temporary): Text
    begin
        exit(Format(Copy.Id) + ' ' + Copy.Name + ' ' + Format(Copy.Amount));
    end;

    local procedure HandOn(Copy: Record "Obs Row"): Text
    begin
        exit(CompanyOf(Copy));
    end;

    local procedure CompanyOf(Copy: Record "Obs Row"): Text
    begin
        exit(Log.Co(Copy.CurrentCompany()));
    end;

    local procedure CopiedCount(Copy: Record "Obs Row"): Text
    var
        Other: Record "Obs Row";
    begin
        Other.Copy(Copy);
        exit(Format(Other.Count()));
    end;

    local procedure RefCount(Copy: Record "Obs Row"): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Copy);
        exit(Format(RecRef.Count()));
    end;

    local procedure RunPage(Copy: Record "Obs Row")
    begin
        Page.RunModal(Page::"Obs Page", Copy);
    end;

    [ModalPageHandler]
    procedure ObsPageHandler(var P: TestPage "Obs Page")
    begin
        P.First();
        Log.Add(P.Name.Value());
    end;
}
