// Neighbors of al-runner issue 10710: Editable() of a control bound to an element of a page array, one test per shape.
// The expected values of the shapes probe corpus PR 2144 measured are BC's; the others are what the plain-variable twin reads
// and never run (refused on main and on the head).
codeunit 51260 "NAE Tests"
{
    Subtype = Test;

    [Test]
    procedure CardHost_ListPart_Plain_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Plain.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Plain_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Plain.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Dec_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Dec_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Int_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Int.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Int_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Int.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Txt_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Txt.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Txt_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Txt.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Cod_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Cod.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Cod_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Cod.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Bool_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Bool.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Bool_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Bool.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Dat_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dat.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Dat_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Dat.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Opt_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Opt.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Opt_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Opt.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_OwnOff_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.OwnOff.Editable()) <> 'No' then
            Error('CardHost_ListPart_OwnOff_OpenEdit: Editable() is %1, expected No', Format(P.Cells.OwnOff.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_OwnOn_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.OwnOn.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_OwnOn_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.OwnOn.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Dec_OpenView()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenView();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Dec_OpenView: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure VarPartHost_ListPart_Dec()
    var
        P: TestPage "NAE Var Part Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('VarPartHost_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_CardPart_Dec()
    var
        P: TestPage "NAE Card Part Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('CardHost_CardPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure OwnCard_Dec_OpenEdit()
    var
        P: TestPage "NAE Own Card";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('OwnCard_Dec_OpenEdit: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure OwnCard_Dec_OpenView()
    var
        P: TestPage "NAE Own Card";
    begin
        InsertRow();
        P.OpenView();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('OwnCard_Dec_OpenView: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure OwnCard_LockedGroup_Dec()
    var
        P: TestPage "NAE Own Card";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.LockedDec.Editable()) <> 'No' then
            Error('OwnCard_LockedGroup_Dec: Editable() is %1, expected No', Format(P.LockedDec.Editable()));
        P.Close();
    end;

    [Test]
    procedure LockedCard_Dec_OpenEdit()
    var
        P: TestPage "NAE Locked Card";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'No' then
            Error('LockedCard_Dec_OpenEdit: Editable() is %1, expected No', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure LockedCard_Dec_OpenView()
    var
        P: TestPage "NAE Locked Card";
    begin
        InsertRow();
        P.OpenView();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('LockedCard_Dec_OpenView: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure List_Dec_OpenEdit()
    var
        P: TestPage "NAE List";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('List_Dec_OpenEdit: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure ReadOnlyList_Dec()
    var
        P: TestPage "NAE RO List";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'No' then
            Error('ReadOnlyList_Dec: Editable() is %1, expected No', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure ReadOnlyList_Dec_OpenView()
    var
        P: TestPage "NAE RO List";
    begin
        InsertRow();
        P.OpenView();
        if Format(P.Dec.Editable()) <> 'No' then
            Error('ReadOnlyList_Dec_OpenView: Editable() is %1, expected No', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_Empty()
    var
        P: TestPage "NAE Insert List";
    begin
        DeleteRows();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_Empty: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_NewLine()
    var
        P: TestPage "NAE Insert List";
    begin
        InsertRow();
        P.OpenEdit();
        P.New();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_NewLine: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertCard_Dec_OpenNew()
    var
        P: TestPage "NAE Insert Card";
    begin
        InsertRow();
        P.OpenNew();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertCard_Dec_OpenNew: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure VisibleVarHost_ListPart_Dec()
    var
        P: TestPage "NAE Visible Var Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('VisibleVarHost_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertCellsHost_ListPart_Dec_Empty()
    var
        P: TestPage "NAE Insert Cells Host";
    begin
        DeleteRows();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('InsertCellsHost_ListPart_Dec_Empty: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    local procedure InsertRow()
    var
        Row: Record "NAE Row";
    begin
        Row.DeleteAll();
        Row."No." := 'C1';
        Row.Insert();
    end;

    local procedure DeleteRows()
    var
        Row: Record "NAE Row";
    begin
        Row.DeleteAll();
    end;
}

// The shapes the head refuses, as main does: an element type, page type, host, binding, CurrPage.Editable call, page
// extension or way onto the new line probe corpus PR 2144 did not measure, and the part of a read-only Card (measured,
// but the plain-variable path answers otherwise).
codeunit 51261 "NAE Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure CardHost_ListPart_Tim_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Tim.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Tim_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Tim.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Gid_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Gid.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Gid_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Gid.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Dtm_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dtm.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Dtm_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Dtm.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Enm_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Enm.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Enm_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Enm.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_ByIndex_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.ByIndex.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_ByIndex_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.ByIndex.Editable()));
        P.Close();
    end;

    [Test]
    procedure CardHost_ListPart_Grid_OpenEdit()
    var
        P: TestPage "NAE Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Grid.Editable()) <> 'Yes' then
            Error('CardHost_ListPart_Grid_OpenEdit: Editable() is %1, expected Yes', Format(P.Cells.Grid.Editable()));
        P.Close();
    end;

    [Test]
    procedure ReadOnlyCardHost_ListPart_Dec()
    var
        P: TestPage "NAE RO Card Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'No' then
            Error('ReadOnlyCardHost_ListPart_Dec: Editable() is %1, expected No', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure DocumentHost_ListPart_Dec()
    var
        P: TestPage "NAE Document Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('DocumentHost_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure OwnCard_Time()
    var
        P: TestPage "NAE Own Card";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Tim.Editable()) <> 'Yes' then
            Error('OwnCard_Time: Editable() is %1, expected Yes', Format(P.Tim.Editable()));
        P.Close();
    end;

    [Test]
    procedure Worksheet_Dec()
    var
        P: TestPage "NAE Sheet";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('Worksheet_Dec: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InitCard_Dec()
    var
        P: TestPage "NAE Init Card";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InitCard_Dec: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure CurrentRecordCard_Dec()
    var
        P: TestPage "NAE Current Card";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Dec.Editable()) <> 'No' then
            Error('CurrentRecordCard_Dec: Editable() is %1, expected No', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure ActionCard_Dec()
    var
        P: TestPage "NAE Action Card";
    begin
        InsertRow();
        P.OpenEdit();
        P.Lock.Invoke();
        if Format(P.Dec.Editable()) <> 'No' then
            Error('ActionCard_Dec: Editable() is %1, expected No', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure ExtendedPart_Dec()
    var
        P: TestPage "NAE Ext Cells Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'No' then
            Error('ExtendedPart_Dec: Editable() is %1, expected No', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure ShownHost_ListPart_Dec()
    var
        P: TestPage "NAE Shown Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('ShownHost_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InitPart_ListPart_Dec()
    var
        P: TestPage "NAE Init Cells Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('InitPart_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_NextOntoNewLine()
    var
        P: TestPage "NAE Insert List";
    begin
        InsertRow();
        P.OpenEdit();
        P.Last();
        P.Next();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_NextOntoNewLine: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure ReadOnlyCard_Dec_OpenNew()
    var
        P: TestPage "NAE RO Insert Card";
    begin
        DeleteRows();
        P.OpenNew();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('ReadOnlyCard_Dec_OpenNew: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure SourceHost_ListPart_Dec()
    var
        P: TestPage "NAE Other Hosts";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('SourceHost_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure LinkedPart_ListPart_Dec()
    var
        P: TestPage "NAE Other Hosts";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Linked.Dec.Editable()) <> 'Yes' then
            Error('LinkedPart_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Linked.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure GroupedPart_ListPart_Dec()
    var
        P: TestPage "NAE Other Hosts";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Grouped.Dec.Editable()) <> 'Yes' then
            Error('GroupedPart_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Grouped.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_NewThenNextOntoNewLine()
    var
        P: TestPage "NAE Insert List";
    begin
        InsertRow();
        P.OpenEdit();
        P.New();
        P.First();
        P.Last();
        P.Next();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_NewThenNextOntoNewLine: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_NewThenFilterLeavesNoRow()
    var
        P: TestPage "NAE Insert List";
    begin
        InsertRow();
        P.OpenEdit();
        P.New();
        P.Filter.SetFilter("No.", 'Z');
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_NewThenFilterLeavesNoRow: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_EmptyThenFilter()
    var
        P: TestPage "NAE Insert List";
    begin
        DeleteRows();
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'Z');
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_EmptyThenFilter: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertList_Dec_NextOntoNewLineThenEmptied()
    var
        P: TestPage "NAE Insert List";
    begin
        InsertRow();
        P.OpenEdit();
        P.Last();
        P.Next();
        DeleteRows();
        if Format(P.Dec.Editable()) <> 'Yes' then
            Error('InsertList_Dec_NextOntoNewLineThenEmptied: Editable() is %1, expected Yes', Format(P.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure InsertCellsHost_ListPart_Dec_NewThenNext()
    var
        P: TestPage "NAE Insert Cells Host";
    begin
        InsertRow();
        P.OpenEdit();
        P.Cells.New();
        P.Cells.First();
        P.Cells.Last();
        P.Cells.Next();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('InsertCellsHost_ListPart_Dec_NewThenNext: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    [Test]
    procedure FactBoxHost_ListPart_Dec()
    var
        P: TestPage "NAE FactBox Host";
    begin
        InsertRow();
        P.OpenEdit();
        if Format(P.Cells.Dec.Editable()) <> 'Yes' then
            Error('FactBoxHost_ListPart_Dec: Editable() is %1, expected Yes', Format(P.Cells.Dec.Editable()));
        P.Close();
    end;

    local procedure InsertRow()
    var
        Row: Record "NAE Row";
    begin
        Row.DeleteAll();
        Row."No." := 'C1';
        Row.Insert();
    end;

    local procedure DeleteRows()
    var
        Row: Record "NAE Row";
    begin
        Row.DeleteAll();
    end;
}
