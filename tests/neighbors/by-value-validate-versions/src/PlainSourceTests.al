// The row sources whose copy main already gets right: the validated record's view is plain, so main hands on a clean
// copy. In a codeunit of their own, so no refused test before them changes their result.
codeunit 59096 "NB Plain Source Tests"
{
    Subtype = Test;

    var
        Helper: Codeunit "NB Helper";

    [Test]
    procedure ItemPlain()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Plain");
    end;

    [Test]
    procedure ItemTemporary()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Temporary");
    end;

    [Test]
    procedure ItemPreDataItem()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item PreDataItem");
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceRecOnOpenPage()
    begin
        RunSource(1);
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceRecControl()
    begin
        RunSource(2);
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceRecOnAfterGetRecord()
    begin
        RunSource(4);
    end;

    [Test]
    [HandlerFunctions('TempSourceHandler')]
    procedure TempSourceRecFirstRow()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Request Temp Source");
    end;

    local procedure RunSource(Way: Integer)
    var
        Rep: Report "NB Request Source";
    begin
        Helper.Seed();
        Rep.Use(Way);
        Rep.Run();
    end;

    [RequestPageHandler]
    procedure SourceHandler(var Page: TestRequestPage "NB Request Source")
    begin
        Page.EntryCtl.SetValue(1);
        Page.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TempSourceHandler(var Page: TestRequestPage "NB Request Temp Source")
    begin
        Page.Cancel().Invoke();
    end;
}
