namespace NbTwin.Tests;

using NbTwin.Own;
using NbTwin.Reader;

codeunit 79140 "NB Twin Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Integer)
    begin
        Check(Format(Actual), '1');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    [Test]
    procedure PageExtBareField()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.BareField());
    end;

    [Test]
    procedure PageExtRecField()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.RecField());
    end;

    [Test]
    procedure PageExtXRecField()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.XRecField());
    end;

    [Test]
    procedure PageExtLocalRecord()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.LocalRecord());
    end;

    [Test]
    procedure PageExtGlobalRecord()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.GlobalRecord());
    end;

    [Test]
    procedure PageExtBareWithGlobalOfTwin()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.BareWithGlobalOfTwin());
    end;

    [Test]
    procedure PageGlobalRecord()
    var
        P: Page "NB Own Page";
    begin
        Check(P.GlobalRecord());
    end;

    [Test]
    procedure PageXRecField()
    var
        P: Page "NB Own Page";
    begin
        Check(P.XRecField());
    end;

    [Test]
    procedure ReportExtDataItem()
    var
        Rep: Report "NB Item List";
    begin
        Check(Rep.DataItemRecord());
    end;

    [Test]
    procedure ReportTrigger()
    var
        Item: Record "NB Item";
        Rep: Report "NB Twin Report";
    begin
        Item.Id := 1;
        Item.Insert();
        Rep.RunModal();
        Check(Rep.Ordinals(), '1|1');
    end;

    [Test]
    procedure XmlPortTableElement()
    var
        Xml: XmlPort "NB Twin XmlPort";
    begin
        Check(Xml.TableElementRecord());
    end;

    [Test]
    procedure TableBareInTable()
    var
        Row: Record "NB Twin Table";
    begin
        Check(Row.BareInTable());
    end;

    [Test]
    procedure TableRecInTable()
    var
        Row: Record "NB Twin Table";
    begin
        Check(Row.RecInTable());
    end;

    [Test]
    procedure TableXRecInTable()
    var
        Row: Record "NB Twin Table";
    begin
        Check(Row.XRecInTable());
    end;

    [Test]
    procedure TableNoRec()
    var
        Item: Record "NB Item";
    begin
        Codeunit.Run(Codeunit::"NB Twin TableNo", Item);
        Check(Item.Id);
    end;

    [Test]
    procedure TableNoBare()
    var
        Item: Record "NB Item";
    begin
        Codeunit.Run(Codeunit::"NB Twin TableNo Bare", Item);
        Check(Item.Id);
    end;

    [Test]
    procedure WithRecord()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.WithRecord());
    end;

    [Test]
    procedure WithRecordMember()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.WithRecordMember());
    end;

    [Test]
    procedure ArrayElement()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.ArrayElement());
    end;

    [Test]
    procedure ThisGlobal()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.ThisGlobal());
    end;

    [Test]
    procedure CallResult()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.CallResult());
    end;

    [Test]
    procedure LocalRecordRead()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.LocalRecordRead());
    end;

    [Test]
    procedure CaseLabel()
    var
        R: Codeunit "NB Twin Receivers";
    begin
        Check(R.CaseLabel());
    end;

    [Test]
    procedure QueryTriggerLocal()
    var
        Q: Query "NB Twin Query";
    begin
        Q.Open();
        Q.Close();
    end;

    // Last: a refusal flags every test that runs after it.
    [Test]
    procedure PageExtMemberOnlyTwinHas()
    var
        Card: Page "NB Item Card";
    begin
        Check(Card.MemberOnlyTwinHas());
    end;
}
