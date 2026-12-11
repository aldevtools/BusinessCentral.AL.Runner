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

    local procedure InsertRow()
    var
        Row: Record "NAE Row";
    begin
        Row.DeleteAll();
        Row."No." := 'C1';
        Row.Insert();
    end;
}

// The shapes the head refuses, as main does: an element type, page type, host or binding probe corpus PR 2144 did not
// measure, and the part of a read-only Card (measured, but the plain-variable path answers otherwise).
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

    local procedure InsertRow()
    var
        Row: Record "NAE Row";
    begin
        Row.DeleteAll();
        Row."No." := 'C1';
        Row.Insert();
    end;
}
