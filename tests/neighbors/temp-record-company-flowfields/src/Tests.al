codeunit 50100 "NTC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        OtherTok: Label 'NTC OTHER', Locked = true;

    local procedure Initialize()
    var
        Company: Record Company;
        Line: Record "NTC Line";
    begin
        if not Company.Get(OtherTok) then begin
            Company.Init();
            Company.Name := OtherTok;
            Company.Insert();
            Commit();
        end;
        Line.DeleteAll();
        Line."Row Id" := 1;
        Line.Amount := 102;
        Line.Insert();
        Line.ChangeCompany(OtherTok);
        Line.DeleteAll();
        Line.Amount := 102000;
        Line.Insert();
    end;

    local procedure NewTemp(var Row: Record "NTC Row" temporary)
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
    end;

    local procedure Where(Company: Text): Text
    begin
        if Company = CompanyName() then
            exit('S');
        if Company = OtherTok then
            exit('O');
        exit('?' + Company);
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure St(var Row: Record "NTC Row" temporary): Text
    begin
        Row.CalcFields(SumF);
        exit(Where(Row.CurrentCompany()) + ' ' + Format(Row.SumF, 0, 9));
    end;

    [Test]
    procedure CalcFields_AfterChangeCompany()
    var
        A: Record "NTC Row" temporary;
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        Expect('O 102000', St(A));
    end;

    [Test]
    procedure CalcFields_NeverChanged()
    var
        A: Record "NTC Row" temporary;
    begin
        Initialize();
        NewTemp(A);
        Expect('S 102', St(A));
    end;

    [Test]
    procedure Filter_OnAShare()
    var
        A: Record "NTC Row" temporary;
        B: Record "NTC Row" temporary;
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        B.Copy(A, true);
        B.SetRange(SumF, 102000);
        Expect('1', Format(B.Count()));
        B.SetRange(SumF, 102);
        Expect('0', Format(B.Count()));
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure PageControl_RunModalOfTheRecord()
    var
        A: Record "NTC Row" temporary;
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        Page.RunModal(Page::"NTC Card", A);
    end;

    [ModalPageHandler]
    procedure CardHandler(var Card: TestPage "NTC Card")
    begin
        Expect('102000', Format(Card.SumF.AsDecimal(), 0, 9));
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure PageControl_ListLoadedByShare()
    var
        A: Record "NTC Row" temporary;
        ListPage: Page "NTC Temp List";
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        ListPage.Load(A);
        ListPage.RunModal();
    end;

    [ModalPageHandler]
    procedure ListHandler(var List: TestPage "NTC Temp List")
    begin
        List.First();
        Expect('102000', Format(List.SumF.AsDecimal(), 0, 9));
    end;

    [Test]
    procedure DeletedCompany_ReadsSessionCompany()
    var
        A: Record "NTC Row" temporary;
        Company: Record Company;
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        Commit();
        Company.Get(OtherTok);
        Company.Delete();
        Commit();
        A.CalcFields(SumF);
        Expect('102', Format(A.SumF, 0, 9));
    end;

    [Test]
    procedure Clear_AfterChangeCompany()
    var
        A: Record "NTC Row" temporary;
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        Clear(A);
        A.Id := 1;
        Expect('S 102', St(A));
    end;

    [Test]
    procedure Duplicate_AfterChangeCompany()
    var
        A: Record "NTC Row" temporary;
        RecRef: RecordRef;
        Copied: RecordRef;
        FldRef: FieldRef;
    begin
        Initialize();
        NewTemp(A);
        A.ChangeCompany(OtherTok);
        RecRef.GetTable(A);
        RecRef.ChangeCompany(OtherTok);
        Copied := RecRef.Duplicate();
        FldRef := Copied.Field(2);
        FldRef.CalcField();
        Expect('S 102000', Where(Copied.CurrentCompany()) + ' ' + Format(FldRef.Value, 0, 9));
    end;

    [Test]
    procedure TableTypeTemporary_CalcFields()
    var
        Kind: Record "NTC Temp Kind";
    begin
        Initialize();
        Kind.Id := 1;
        Kind.Insert();
        Kind.ChangeCompany(OtherTok);
        Kind.CalcFields(SumF);
        Expect('O 102', Where(Kind.CurrentCompany()) + ' ' + Format(Kind.SumF, 0, 9));
    end;

    [Test]
    procedure TableTypeTemporary_Clear()
    var
        Kind: Record "NTC Temp Kind";
    begin
        Initialize();
        Kind.ChangeCompany(OtherTok);
        Clear(Kind);
        Expect('O', Where(Kind.CurrentCompany()));
    end;

    [Test]
    procedure TableTypeTemporary_Duplicate()
    var
        Kind: Record "NTC Temp Kind";
        RecRef: RecordRef;
        Copied: RecordRef;
    begin
        Initialize();
        RecRef.Open(Database::"NTC Temp Kind");
        RecRef.ChangeCompany(OtherTok);
        Copied := RecRef.Duplicate();
        Expect('O', Where(Copied.CurrentCompany()));
    end;

    [Test]
    procedure ArrayElement_ThatDidNotChange()
    var
        A: array[2] of Record "NTC Row" temporary;
    begin
        Initialize();
        NewTemp(A[1]);
        A[1].ChangeCompany(OtherTok);
        A[2].Id := 1;
        Expect('S 102', St(A[2]));
    end;

    [Test]
    procedure GetTable_AfterChangeCompany()
    var
        A: Record "NTC Row" temporary;
        RecRef: RecordRef;
    begin
        Initialize();
        A.Id := 1;
        A.ChangeCompany(OtherTok);
        RecRef.GetTable(A);
        Expect('S 102000', StRef(RecRef));
        Expect('O 102000', St(A));
    end;

    [Test]
    procedure TableTypeTemporary_GetTable()
    var
        Kind: Record "NTC Temp Kind";
        RecRef: RecordRef;
    begin
        Initialize();
        Kind.ChangeCompany(OtherTok);
        RecRef.GetTable(Kind);
        Expect('S 102', StRef(RecRef));
        Expect('O', Where(Kind.CurrentCompany()));
    end;

    // Nest rows of row 1: lines 1 to 3 in S, 1 to 4 in O. Sub rows over 1000: line 3 in S, lines 1, 2 and 4 in O.
    // The count is 1 with both levels in S, 3 with both in O, 2 with the nest rows of S and the sub rows of O.
    local procedure InitializeNest()
    var
        Nest: Record "NTC Nest";
        Sub: Record "NTC Sub";
    begin
        Initialize();
        Nest.DeleteAll();
        Sub.DeleteAll();
        AddNest('', 3);
        AddSub('', 3);
        Nest.ChangeCompany(OtherTok);
        Nest.DeleteAll();
        Sub.ChangeCompany(OtherTok);
        Sub.DeleteAll();
        AddNest(OtherTok, 4);
        AddSub(OtherTok, 1);
        AddSub(OtherTok, 2);
        AddSub(OtherTok, 4);
    end;

    local procedure AddNest(CompanyToUse: Text; Lines: Integer)
    var
        Nest: Record "NTC Nest";
        LineNo: Integer;
    begin
        if CompanyToUse <> '' then
            Nest.ChangeCompany(CompanyToUse);
        for LineNo := 1 to Lines do begin
            Nest."Row Id" := 1;
            Nest."Line No." := LineNo;
            Nest.Insert();
        end;
    end;

    local procedure AddSub(CompanyToUse: Text; LineNo: Integer)
    var
        Sub: Record "NTC Sub";
    begin
        if CompanyToUse <> '' then
            Sub.ChangeCompany(CompanyToUse);
        Sub."Row Id" := 1;
        Sub."Line No." := LineNo;
        Sub.Amount := 2000;
        Sub.Insert();
    end;

    [Test]
    procedure NestedCondition_TemporaryVariable()
    var
        A: Record "NTC Row" temporary;
    begin
        InitializeNest();
        A.Id := 1;
        A.ChangeCompany(OtherTok);
        A.CalcFields(NestedF);
        Expect('3', Format(A.NestedF, 0, 9));
    end;

    [Test]
    procedure NestedCondition_TableTypeTemporary()
    var
        Kind: Record "NTC Temp Kind";
    begin
        InitializeNest();
        Kind.Id := 1;
        Kind.ChangeCompany(OtherTok);
        Kind.CalcFields(NestedF);
        Expect('1', Format(Kind.NestedF, 0, 9));
    end;

    [Test]
    procedure NestedCondition_DeletedCompany_KeepsMain()
    var
        A: Record "NTC Row" temporary;
        Company: Record Company;
    begin
        InitializeNest();
        A.Id := 1;
        A.ChangeCompany(OtherTok);
        Commit();
        Company.Get(OtherTok);
        Company.Delete();
        Commit();
        A.CalcFields(NestedF);
        Expect('0', Format(A.NestedF, 0, 9));
    end;

    local procedure StRef(var RecRef: RecordRef): Text
    var
        FldRef: FieldRef;
    begin
        RecRef.Field(1).Value := 1;
        FldRef := RecRef.Field(2);
        FldRef.CalcField();
        exit(Where(RecRef.CurrentCompany()) + ' ' + Format(FldRef.Value, 0, 9));
    end;
}
