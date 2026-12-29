// What a No (and a Yes) of each form does, per page type and per call that saves the row. Expected values: the cells
// BC gave for the matrix of corpus PR 3020.
codeunit 78662 "Neighbors BE Answer Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "Neighbors BE State";
        FilteredErr: Label 'Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''', Locked = true;

    // The tests that pass on main come first: main flags every test after the first one it does not run.
    [Test]
    procedure Modify_NCard_ExtBare()
    begin
        ModifyNCard('X:bare', 'b');
    end;

    [Test]
    procedure Modify_NCard_Yes()
    begin
        ModifyNCard('', 'b');
    end;

    [Test]
    procedure Modify_NList_Yes()
    begin
        ModifyNList('', 'b');
    end;

    [Test]
    procedure InsertByWrite_NCard_ExtBare()
    begin
        InsertByWriteNCard('X:bare', false);
    end;

    [Test]
    procedure Modify_NList_ExtNo()
    begin
        ModifyNList('X:no', 'a');
    end;

    [Test]
    procedure Modify_NList_ExtNo_BackOnTheRow()
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start('X:no');
        Seed(1);
        Seed(2);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Next();
        P.Previous();
        Check(P.Name.Value(), 'b');
        P.Name.SetValue('c');
        P.Close();
        Check(Stored(1), 'a');
    end;

    [Test]
    procedure InsertByWrite_NCard_ExtNo()
    begin
        InsertByWriteNCard('X:no', true);
    end;

    [Test]
    procedure InsertByWrite_NList_ExtNo()
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start('X:no');
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        Filtered();
    end;

    [Test]
    procedure InsertByClose_NCard_ExtNo()
    begin
        InsertByCloseNCard('X:no', '-');
    end;

    [Test]
    procedure InsertByClose_NList_ExtNo()
    begin
        InsertByCloseNList('X:no');
    end;

    [Test]
    procedure Modify_ReturnValueNamedLikeAField()
    var
        P: TestPage "Neighbors BE Member";
    begin
        Start('');
        Seed(1);
        P.OpenEdit();
        P.First();
        P.NameField.SetValue('b');
        P.Close();
        Check(Stored(1), 'b');
        Check(S.Trace(), 'b;');
    end;

    [Test]
    procedure Modify_NCard_OwnNo()
    begin
        ModifyNCard('O:no', 'a');
    end;

    [Test]
    procedure Modify_NCard_ExtNo()
    begin
        ModifyNCard('X:no', 'a');
    end;

    [Test]
    procedure Modify_NCard_OwnBare()
    begin
        ModifyNCard('O:bare', 'b');
    end;

    [Test]
    procedure Modify_UCard_OwnNo()
    begin
        ModifyUCard('O:no', 'a');
    end;

    [Test]
    procedure Modify_UCard_ExtNo()
    begin
        ModifyUCard('X:no', 'a');
    end;

    [Test]
    procedure Modify_UCard_OwnBare()
    begin
        ModifyUCard('O:bare', 'b');
    end;

    [Test]
    procedure Modify_UCard_ExtBare()
    begin
        ModifyUCard('X:bare', 'b');
    end;

    [Test]
    procedure Modify_UCard_End()
    begin
        ModifyUCard('', 'b');
    end;

    [Test]
    procedure Modify_NList_OwnNo()
    begin
        ModifyNList('O:no', 'a');
    end;

    [Test]
    procedure Modify_UList_OwnNo()
    begin
        ModifyUList('O:no', 'a');
    end;

    [Test]
    procedure Modify_UList_ExtNo()
    begin
        ModifyUList('X:no', 'a');
    end;

    [Test]
    procedure Modify_UList_End()
    begin
        ModifyUList('', 'b');
    end;

    [Test]
    procedure Modify_Part_OwnNo()
    var
        H: TestPage "Neighbors BE Host";
    begin
        StartPart('O:no');
        Seed(1);
        H.OpenEdit();
        H.Lines.First();
        H.Lines.Name.SetValue('b');
        H.Close();
        Check(Stored(1), 'a');
        Check(S.Trace(), 'm;');
    end;

    [Test]
    procedure Modify_NCard_BackOnTheRow()
    var
        P: TestPage "Neighbors BE NCard";
    begin
        Start('O:no');
        Seed(1);
        Seed(2);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Next();
        P.Previous();
        Check(P.Name.Value(), 'a');
        P.Close();
        Check(Stored(1), 'a');
    end;

    [Test]
    procedure Modify_NList_BackOnTheRow()
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start('O:no');
        Seed(1);
        Seed(2);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Next();
        P.Previous();
        Check(P.Name.Value(), 'b');
        P.Close();
        Check(Stored(1), 'a');
    end;

    [Test]
    procedure Modify_UList_BackOnTheRow()
    var
        P: TestPage "Neighbors BE UList";
    begin
        Start('O:no');
        Seed(1);
        Seed(2);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Next();
        P.Previous();
        Check(P.Name.Value(), 'b');
        P.Close();
        Check(Stored(1), 'a');
    end;

    [Test]
    procedure Modify_Part_BackOnTheRow()
    var
        H: TestPage "Neighbors BE Host";
    begin
        StartPart('O:no');
        Seed(1);
        Seed(2);
        H.OpenEdit();
        H.Lines.First();
        H.Lines.Name.SetValue('b');
        H.Lines.Next();
        H.Lines.Previous();
        Check(H.Lines.Name.Value(), 'b');
        H.Close();
        Check(Stored(1), 'a');
    end;

    // No cell: an exit(false) keeps the answer main gives.
    [Test]
    procedure Modify_UList_BackByFirst()
    var
        P: TestPage "Neighbors BE UList";
    begin
        Start('O:no');
        Seed(1);
        Seed(2);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Next();
        P.First();
        Check(P.Name.Value(), 'a');
    end;

    [Test]
    procedure InsertByWrite_NCard_OwnNo()
    begin
        InsertByWriteNCard('O:no', true);
    end;

    [Test]
    procedure InsertByWrite_NCard_OwnBare()
    begin
        InsertByWriteNCard('O:bare', false);
    end;

    [Test]
    procedure InsertByWrite_UCard_OwnNo()
    begin
        InsertByWriteUCard('O:no', true);
    end;

    [Test]
    procedure InsertByWrite_UCard_ExtNo()
    begin
        InsertByWriteUCard('X:no', true);
    end;

    [Test]
    procedure InsertByWrite_UCard_OwnBare()
    begin
        InsertByWriteUCard('O:bare', false);
    end;

    [Test]
    procedure InsertByWrite_UCard_ExtBare()
    begin
        InsertByWriteUCard('X:bare', false);
    end;

    [Test]
    procedure InsertByWrite_UCard_End()
    begin
        InsertByWriteUCard('', false);
    end;

    [Test]
    procedure InsertByWrite_NList_OwnNo()
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start('O:no');
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        Filtered();
    end;

    [Test]
    procedure InsertByWrite_UList_OwnNo()
    var
        P: TestPage "Neighbors BE UList";
    begin
        Start('O:no');
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        Filtered();
    end;

    [Test]
    procedure InsertByWrite_Part_OwnNo()
    var
        H: TestPage "Neighbors BE Host";
    begin
        StartPart('O:no');
        H.OpenEdit();
        H.Lines.New();
        H.Lines.Id.SetValue(1);
        asserterror H.Lines.Name.SetValue('b');
        Filtered();
    end;

    [Test]
    procedure InsertByClose_NCard_OwnNo()
    begin
        InsertByCloseNCard('O:no', '-');
    end;

    [Test]
    procedure InsertByClose_NCard_OwnBare()
    begin
        InsertByCloseNCard('O:bare', '');
    end;

    [Test]
    procedure InsertByClose_UCard_OwnNo()
    begin
        InsertByCloseUCard('O:no', '-');
    end;

    [Test]
    procedure InsertByClose_UCard_ExtNo()
    begin
        InsertByCloseUCard('X:no', '-');
    end;

    [Test]
    procedure InsertByClose_UCard_End()
    begin
        InsertByCloseUCard('', '');
    end;

    [Test]
    procedure InsertByClose_NList_OwnNo()
    begin
        InsertByCloseNList('O:no');
    end;

    [Test]
    procedure InsertByClose_UList_ExtNo()
    var
        P: TestPage "Neighbors BE UList";
    begin
        Start('X:no');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Close();
        Check(Stored(1), '-');
        Check(S.Trace(), 'i;xi;');
    end;

    [Test]
    procedure InsertByNext_NCard_OwnNo()
    var
        P: TestPage "Neighbors BE NCard";
    begin
        Start('O:no');
        Seed(2);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Next();
        P.Close();
        Check(Stored(1), '-');
    end;

    // No cell: how the client comes back by First. A named No is refused at that step. Last, so that the refusal flags no
    // other test.
    [Test]
    procedure Modify_NList_BackByFirst()
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start('O:no');
        Seed(1);
        Seed(2);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Next();
        P.First();
        S.Log(P.Name.Value());
    end;

    local procedure ModifyNCard(Mode: Text; Want: Text)
    var
        P: TestPage "Neighbors BE NCard";
    begin
        Start(Mode);
        Seed(1);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Close();
        Check(Stored(1), Want);
        Check(S.Trace(), 'm;xm;');
    end;

    local procedure ModifyUCard(Mode: Text; Want: Text)
    var
        P: TestPage "Neighbors BE UCard";
    begin
        Start(Mode);
        Seed(1);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Close();
        Check(Stored(1), Want);
        Check(S.Trace(), 'm;xm;');
    end;

    local procedure ModifyNList(Mode: Text; Want: Text)
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start(Mode);
        Seed(1);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Close();
        Check(Stored(1), Want);
        Check(S.Trace(), 'm;xm;');
    end;

    local procedure ModifyUList(Mode: Text; Want: Text)
    var
        P: TestPage "Neighbors BE UList";
    begin
        Start(Mode);
        Seed(1);
        P.OpenEdit();
        P.First();
        P.Name.SetValue('b');
        P.Close();
        Check(Stored(1), Want);
        Check(S.Trace(), 'm;xm;');
    end;

    local procedure InsertByWriteNCard(Mode: Text; Fails: Boolean)
    var
        P: TestPage "Neighbors BE NCard";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        if Fails then begin
            asserterror P.Name.SetValue('b');
            Filtered();
            exit;
        end;
        P.Name.SetValue('b');
        P.Close();
        Check(Stored(1), 'b');
    end;

    local procedure InsertByWriteUCard(Mode: Text; Fails: Boolean)
    var
        P: TestPage "Neighbors BE UCard";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        if Fails then begin
            asserterror P.Name.SetValue('b');
            Filtered();
            exit;
        end;
        P.Name.SetValue('b');
        P.Close();
        Check(Stored(1), 'b');
    end;

    local procedure InsertByCloseNCard(Mode: Text; Want: Text)
    var
        P: TestPage "Neighbors BE NCard";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Close();
        Check(Stored(1), Want);
        Check(S.Trace(), 'i;xi;');
    end;

    local procedure InsertByCloseUCard(Mode: Text; Want: Text)
    var
        P: TestPage "Neighbors BE UCard";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Close();
        Check(Stored(1), Want);
        Check(S.Trace(), 'i;xi;');
    end;

    local procedure InsertByCloseNList(Mode: Text)
    var
        P: TestPage "Neighbors BE NList";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Close();
        Check(Stored(1), '-');
        Check(S.Trace(), 'i;xi;');
    end;

    local procedure Filtered()
    begin
        Check(GetLastErrorText(), FilteredErr);
        Check(Stored(1), '-');
    end;

    local procedure Start(Mode: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        S.Init(Mode);
        Commit();
    end;

    local procedure StartPart(Mode: Text)
    var
        Head: Record "Neighbors BE Head";
    begin
        Head.DeleteAll();
        Head.Id := 1;
        Head.Insert();
        Start(Mode);
    end;

    local procedure Seed(Id: Integer)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.Id := Id;
        Row.Name := 'a';
        Row.Insert();
    end;

    local procedure Stored(Id: Integer): Text
    var
        Row: Record "Neighbors BE Row";
    begin
        if Row.Get(Id) then
            exit(Row.Name);
        exit('-');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1> want <%2>', Got, Want);
    end;
}
