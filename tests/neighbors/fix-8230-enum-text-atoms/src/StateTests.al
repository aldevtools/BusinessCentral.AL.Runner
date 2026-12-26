codeunit 50174 "EA State Tests"
{
    Subtype = Test;

    [Test]
    procedure S01_OpenEditList_ReplacedReadsNumber()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), '1');
        P.Close();
    end;

    [Test]
    procedure S02_OpenViewList_ReplacedReadsNumber()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenView();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), '1');
        P.Close();
    end;

    [Test]
    procedure S03_OpenEditTempWorksheet_ReplacedReadsNumber()
    var
        P: TestPage "ES WT";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), '1');
        P.Close();
    end;

    [Test]
    procedure S04_ListWithOnFindRecord_Replaced()
    var
        P: TestPage "ES LD Find";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.Close();
    end;

    [Test]
    procedure S05_FirstValueReadsCaption()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.Close();
    end;

    [Test]
    procedure S06_SecondFieldAfterReplaceReadsCaption()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(Other, 'Quote');
        Check(P.Filter.GetFilter(Other), 'Quote');
        P.Close();
    end;

    [Test]
    procedure S07_EarlierFieldAfterReplaceReadsNumber()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(Other, 'Order');
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(Other), '1');
        P.Close();
    end;

    [Test]
    procedure S08_ReplacedByOr()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order|Quote');
        Check(P.Filter.GetFilter(DocType), 'Order|Quote');
        P.Close();
    end;

    [Test]
    procedure S09_BooleanAfterEnumStart()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(Flag, '<>No');
        P.Filter.SetFilter(Flag, 'Yes');
        Check(P.Filter.GetFilter(Flag), 'Yes');
        P.Close();
    end;

    [Test]
    procedure S10_OptionAfterEnumStart()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(Choice, '<>Alpha');
        P.Filter.SetFilter(Choice, 'Beta');
        Check(P.Filter.GetFilter(Choice), 'Beta');
        P.Close();
    end;

    [Test]
    procedure S11_BooleanOnly_NoStart()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(Flag, '<>No');
        P.Filter.SetFilter(Flag, 'Yes');
        Check(P.Filter.GetFilter(Flag), 'Yes');
        P.Close();
    end;

    [Test]
    procedure S12_Card_Replaced()
    var
        P: TestPage "ES Card";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.Close();
    end;

    [Test]
    procedure S13_ClearThenValue()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.OpenEdit();
        P.Filter.SetFilter(DocType, 'Order');
        P.Filter.SetFilter(DocType, '');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.Close();
    end;

    [Test]
    procedure S14_Trap_Replaced()
    var
        P: TestPage "ES LD";
    begin
        Fill();
        P.Trap();
        Page.Run(Page::"ES LD");
        P.Filter.SetFilter(DocType, '<>Order');
        P.Filter.SetFilter(DocType, 'Order');
        Check(P.Filter.GetFilter(DocType), 'Order');
        P.Close();
    end;

    local procedure Fill()
    var
        Line: Record "ES Line";
    begin
        Line.DeleteAll();
        Line.Id := 1;
        Line.DocType := Line.DocType::"Order";
        Line.Other := Line.Other::"Order";
        Line.Flag := true;
        Line.Choice := 1;
        Line.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
