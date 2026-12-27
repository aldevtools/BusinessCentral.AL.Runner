codeunit 59095 "NB Source Tests"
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
    procedure ItemLinked()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Linked");
    end;

    [Test]
    procedure ItemRunWithFilteredRecord()
    var
        Attr: Record "NB Attr";
    begin
        Helper.Seed();
        Attr.SetRange(ID, 2);
        Report.Run(Report::"NB Item Filtered", false, false, Attr);
    end;

    [Test]
    [HandlerFunctions('FilterHandler')]
    procedure ItemRequestPageFilter()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Filtered");
    end;

    [Test]
    procedure ItemTemporary()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Temporary");
    end;

    [Test]
    procedure ItemSortedByName()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Sorted");
    end;

    [Test]
    procedure ItemPreDataItem()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item PreDataItem");
    end;

    [Test]
    procedure ItemNoRow()
    var
        Attr: Record "NB Attr";
    begin
        Helper.Seed();
        Attr.SetRange(ID, 99);
        Report.Run(Report::"NB Item No Row", false, false, Attr);
    end;

    [Test]
    procedure ItemWhere()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Item Where");
    end;

    [Test]
    procedure ItemUpperWhere()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Upper Where");
    end;

    [Test]
    [HandlerFunctions('OnInitHandler')]
    procedure RequestOnInit()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Request OnInit");
    end;

    [Test]
    [HandlerFunctions('TriggerHandler')]
    procedure RequestControlOnValidate()
    begin
        RunTriggers(1);
    end;

    [Test]
    [HandlerFunctions('TriggerHandler')]
    procedure RequestOnClosePage()
    begin
        RunTriggers(2);
    end;

    [Test]
    [HandlerFunctions('TriggerHandler')]
    procedure RequestOnQueryClosePage()
    begin
        RunTriggers(3);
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
    procedure SourceLocalControl()
    begin
        RunSource(3);
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceRecOnAfterGetRecord()
    begin
        RunSource(4);
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceLocalOnAfterGetRecord()
    begin
        RunSource(5);
    end;

    [Test]
    [HandlerFunctions('SourceHandler')]
    procedure SourceLocalOnAfterGetCurrRecord()
    begin
        RunSource(6);
    end;

    [Test]
    [HandlerFunctions('TempSourceHandler')]
    procedure TempSourceRecFirstRow()
    begin
        Helper.Seed();
        Report.Run(Report::"NB Request Temp Source");
    end;

    local procedure RunTriggers(Way: Integer)
    var
        Rep: Report "NB Request Triggers";
    begin
        Helper.Seed();
        Rep.Use(Way);
        Rep.Run();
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
    procedure FilterHandler(var Page: TestRequestPage "NB Item Filtered")
    begin
        Page.Item.SetFilter(ID, '>0');
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure OnInitHandler(var Page: TestRequestPage "NB Request OnInit")
    begin
        Page.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TriggerHandler(var Page: TestRequestPage "NB Request Triggers")
    begin
        Page.EntryCtl.SetValue(1);
        Page.Cancel().Invoke();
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
