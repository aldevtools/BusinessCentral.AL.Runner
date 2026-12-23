namespace NbTwin.Tests;

using NbTwin.Own;
using NbTwin.Reader;

codeunit 79140 "NB Twin Review Tests"
{
    Subtype = Test;

    var
        RecCell: Text;
        LocalCell: Text;
        ExtCell: Text;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    local procedure OpenRequestPage(var Request: Report "NB Request")
    begin
        Request.UseRequestPage(true);
        Request.RunModal();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure RequestPageRec()
    var
        Request: Report "NB Request";
    begin
        OpenRequestPage(Request);
        Check(RecCell, '1');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure RequestPageLocalAndGlobal()
    var
        Request: Report "NB Request";
    begin
        OpenRequestPage(Request);
        Check(LocalCell, '1|1');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure RequestPageExtensionLocal()
    var
        Request: Report "NB Request";
    begin
        OpenRequestPage(Request);
        Check(ExtCell, '1');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure ReportGlobalRecord()
    var
        Request: Report "NB Request";
    begin
        OpenRequestPage(Request);
        Check(Format(Request.GlobalInTrigger()), '1');
    end;

    [RequestPageHandler]
    procedure Handler(var RequestPage: TestRequestPage "NB Request")
    begin
        RecCell := RequestPage.RecCell.Value();
        LocalCell := RequestPage.LocalCell.Value();
        ExtCell := RequestPage.ExtCell.Value();
        RequestPage.OK().Invoke();
    end;

    [Test]
    procedure TableTriggerXRec()
    var
        Row: Record "NB Trigger Row";
    begin
        Row.Insert(true);
        Check(Format(Row.XRecOrdinal), '1');
    end;

    [Test]
    procedure TableTriggerGlobalRecord()
    var
        Row: Record "NB Trigger Row";
    begin
        Row.Id := 2;
        Row.Insert(true);
        Check(Format(Row.GlobalOrdinal), '1');
    end;

    [Test]
    procedure ValueParameter()
    var
        Item: Record "NB Item";
        P: Codeunit "NB Parameters";
    begin
        Check(Format(P.ByValue(Item)), '1');
    end;

    [Test]
    procedure VarParameter()
    var
        Item: Record "NB Item";
        P: Codeunit "NB Parameters";
    begin
        Check(Format(P.ByReference(Item)), '1');
    end;
}
