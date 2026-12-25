codeunit 50310 "X Holder Tests"
{
    Subtype = Test;

    var
        P: Codeunit Prov;

    [Test]
    procedure OfRecords_Read()
    begin
        Check(P.Read_OfRecords());
    end;

    [Test]
    procedure OfRecords_Copy()
    begin
        Check(P.Copy_OfRecords());
    end;

    [Test]
    procedure OfInterface_Read()
    begin
        Check(P.Read_OfInterface());
    end;

    [Test]
    procedure OfInterface_Copy()
    begin
        Check(P.Copy_OfInterface());
    end;

    [Test]
    procedure OfVariant_Read()
    begin
        Check(P.Read_OfVariant());
    end;

    [Test]
    procedure OfVariant_Copy()
    begin
        Check(P.Copy_OfVariant());
    end;

    [Test]
    procedure OfCodeunits_Read()
    begin
        Check(P.Read_OfCodeunits());
    end;

    [Test]
    procedure OfCodeunits_Copy()
    begin
        Check(P.Copy_OfCodeunits());
    end;

    [Test]
    procedure OfCall_Read()
    begin
        Check(P.Read_OfCall());
    end;

    [Test]
    procedure OfCall_Copy()
    begin
        Check(P.Copy_OfCall());
    end;

    [Test]
    procedure OfRow_Read()
    begin
        Check(P.Read_OfRow());
    end;

    [Test]
    procedure OfRow_Copy()
    begin
        Check(P.Copy_OfRow());
    end;

    [Test]
    procedure OfRecord_Read()
    begin
        Check(P.Read_OfRecord());
    end;

    [Test]
    procedure OfRecord_Copy()
    begin
        Check(P.Copy_OfRecord());
    end;

    [Test]
    procedure OfPage_Read()
    begin
        Check(P.Read_OfPage());
    end;

    [Test]
    procedure OfPage_Copy()
    begin
        Check(P.Copy_OfPage());
    end;

    [Test]
    procedure OfReport_Read()
    begin
        Check(P.Read_OfReport());
    end;

    [Test]
    procedure OfReport_Copy()
    begin
        Check(P.Copy_OfReport());
    end;

    [Test]
    procedure OfGlobal_Read()
    begin
        Check(P.Read_OfGlobal());
    end;

    [Test]
    procedure OfGlobal_Copy()
    begin
        Check(P.Copy_OfGlobal());
    end;

    [Test]
    procedure OfCodeunit_Read()
    begin
        Check(P.Read_OfCodeunit());
    end;

    [Test]
    procedure OfCodeunit_Copy()
    begin
        Check(P.Copy_OfCodeunit());
    end;

    [Test]
    procedure Ring1_Read()
    begin
        Check(P.Ring1());
    end;

    [Test]
    procedure Ring2_Read()
    begin
        Check(P.Ring2());
    end;

    [Test]
    procedure Ring3_Read()
    begin
        Check(P.Ring3());
    end;

    [Test]
    procedure OfPageTwo_Read()
    begin
        Check(P.Read_OfPageTwo());
    end;

    [Test]
    procedure OfPageExtension_Read()
    begin
        Check(P.Read_OfPageExtension());
    end;

    [Test]
    procedure OfPageHold_Read()
    begin
        Check(P.Read_OfPageHold());
    end;

    [Test]
    procedure OfGlobalPage_Read()
    begin
        Check(P.Read_OfGlobalPage());
    end;

    [Test]
    procedure OfGlobalReport_Read()
    begin
        Check(P.Read_OfGlobalReport());
    end;

    [Test]
    [HandlerFunctions('Request')]
    procedure OfRequested_Read()
    begin
        Check(P.Read_OfRequested());
    end;

    [Test]
    procedure OfSingle_Read()
    begin
        Check(P.Read_OfSingle());
    end;

    [Test]
    procedure OfGlobalExtension_Read()
    begin
        Check(P.Read_OfGlobalExtension());
    end;

    [Test]
    procedure OfGlobalExtension_Copy()
    begin
        Check(P.Copy_OfGlobalExtension());
    end;

    [Test]
    procedure OfPageInts_Read()
    begin
        Seven(P.Read_IntsOfPage());
    end;

    [Test]
    procedure OfReportInts_Read()
    begin
        Seven(P.Read_IntsOfReport());
    end;

    [RequestPageHandler]
    procedure Request(var R: TestRequestPage "X Req Report")
    begin
        R.OK().Invoke();
    end;

    local procedure Seven(T: Text)
    begin
        if T <> '7' then
            Error('value=<%1>', T);
    end;

    local procedure Check(T: Text)
    begin
        if T <> 'b' then
            Error('value=<%1>', T);
    end;
}
