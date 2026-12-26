// `=0` on Worksheets next to the shapes of corpus PR 2870, one fact changed on each.

codeunit 50110 "HXN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Another app subscribes to an own event of the page with IncludeSender.
    [Test]
    procedure Sender_EqZero()
    var
        P: TestPage "HXN Host Sender";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // Another app subscribes to an own BusinessEvent of the page.
    [Test]
    procedure Business_EqZero()
    var
        P: TestPage "HXN Host Business";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // Another app subscribes to an isolated own event of the page.
    [Test]
    procedure Isolated_EqZero()
    var
        P: TestPage "HXN Host Isolated";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // Another app subscribes to OnOpenPageEvent of the page.
    [Test]
    procedure OpenEvent_EqZero()
    var
        P: TestPage "HXN Host OpenEvent";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // A control of the page itself has the page's variable as Visible, and another app extends the page.
    [Test]
    procedure OwnVis_EqZero()
    var
        P: TestPage "HXN Host OwnVis";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // A control of the extension has a variable as Enabled.
    [Test]
    procedure ExtEnabled_EqZero()
    var
        P: TestPage "HXN Host ExtEnabled";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // A control of the extension has a field of Rec as Visible.
    [Test]
    procedure ExtVisRec_EqZero()
    var
        P: TestPage "HXN Host ExtVisRec";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // Another app subscribes to an own event of the FactBox.
    [Test]
    procedure PartSub_EqZero()
    var
        P: TestPage "HXN Host PartSub";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // The extension of the FactBox has OnAfterGetRecord.
    [Test]
    procedure PartRow_EqZero()
    var
        P: TestPage "HXN Host PartRow";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // The subscriber of an own event with IncludeSender takes the page as its parameter.
    [Test]
    procedure SenderParam_EqZero()
    var
        P: TestPage "HXN Host SenderParam";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    // The FactBox with an OnOpenPage in its extension has no trigger that reads a row: the second text lands on the row shown.
    [Test]
    procedure PartQuiet_EqZero_EqOrder()
    var
        P: TestPage "HXN Host PartQuiet";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(IsHist) + P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        Check(Ids);
    end;

    local procedure Check(Ids: Text)
    begin
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;
}
