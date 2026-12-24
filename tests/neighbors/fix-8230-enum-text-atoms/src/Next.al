codeunit 50151 "EA Next Tests"
{
    Subtype = Test;

    var
        Fill: Codeunit "EA Fill";

    [Test]
    procedure HostFindTrigger_LowerCase()
    var
        P: TestPage "EA WT Find";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure HostFindTrigger_EqSecondAtom()
    var
        P: TestPage "EA WT Find";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Order|=Quote');
        // '=' before a caption is dropped: BC 28.5 reads 'Quote|=Released' as Quote (standalone app, cell EA 'Quote|=Released',
        // 2026-12-24). main read this text as 'Order|Quote'.
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    [Test]
    procedure PartWithTrigger_LowerCase()
    var
        P: TestPage "EA WT Part Trig";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The checks hold main's answer.
    [Test]
    procedure NoControl_LowerCase()
    var
        P: TestPage "EA WT NoCtl";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The checks hold main's answer.
    [Test]
    procedure PageFilter_LowerCase()
    var
        P: TestPage "EA LD PageFilter";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The checks hold main's answer.
    [Test]
    procedure OwnFilter_LowerCase()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Quote');
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The checks hold main's answer.
    [Test]
    procedure Card_EqAtom()
    var
        P: TestPage "EA Card";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The checks hold main's answer.
    [Test]
    procedure Card_LowerCase()
    var
        P: TestPage "EA Card";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The checks hold main's answer.
    [Test]
    procedure Trap_LowerCase()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.Trap();
        Page.Run(Page::"EA LD");
        P.Filter.SetFilter(DocType, 'order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    [Test]
    procedure PartWithoutTrigger_EqAtom()
    var
        P: TestPage "EA WT Part Plain";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure HostFindTrigger_EqAtom_Temp()
    var
        P: TestPage "EA WT Find";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure HostFindTrigger_EqAtom_Database()
    var
        P: TestPage "EA LD Find";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure PartWithTrigger_EqAtom()
    var
        P: TestPage "EA WT Part Trig";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure NoControl_EqAtom()
    var
        P: TestPage "EA WT NoCtl";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    // BC 28.5 reads another value here than the runner: al-runner issue 11655. The runner refuses this case.
    [Test]
    procedure PageFilter_EqAtom()
    var
        P: TestPage "EA LD PageFilter";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    [Test]
    procedure OwnFilter_EqAtom()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, 'Quote');
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), 'Quote');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure NewRow_EqAtom()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.New();
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
    end;

    [Test]
    procedure EqOrdinal()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=1');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure EqOrdinalInList()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=1|Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.First();
        Check(P.IdCtl.Value(), '2');
    end;

    [Test]
    procedure EqCaptionTwice()
    var
        P: TestPage "EA WT";
    begin
        Fill.Rows();
        P.OpenEdit();
        P.FillAction.Invoke();
        P.Filter.SetFilter(DocType, '=Order|=Quote');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    [Test]
    procedure Trap_EqAtom()
    var
        P: TestPage "EA LD";
    begin
        Fill.Rows();
        P.Trap();
        Page.Run(Page::"EA LD");
        P.Filter.SetFilter(DocType, '=Order');
        Check(P.Filter.GetFilter(DocType), '');
        P.First();
        Check(P.IdCtl.Value(), '1');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
