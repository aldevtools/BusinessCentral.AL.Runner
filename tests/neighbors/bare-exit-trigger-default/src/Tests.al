codeunit 78660 "Neighbors Bare Exit Tests"
{
    Subtype = Test;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure CloseBare()
    var
        P: Page "Neighbors BE Close";
    begin
        S.Init('bare');
        Check(Format(P.RunModal()) + ' ' + S.Trace(), Format(Action::OK) + ' q;');
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure CloseBareInIf()
    var
        P: Page "Neighbors BE Close";
    begin
        S.Init('ifbare');
        Check(Format(P.RunModal()) + ' ' + S.Trace(), Format(Action::OK) + ' q;');
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure CloseFalseStays()
    var
        P: Page "Neighbors BE Close";
        A: Action;
    begin
        S.Init('false');
        A := P.RunModal();
        if A = Action::OK then
            Error('closed with %1 %2', A, S.Trace());
    end;

    [ModalPageHandler]
    procedure CloseHandler(var P: TestPage "Neighbors BE Close")
    begin
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('CloseExtHandler')]
    procedure CloseBareExtension()
    var
        P: Page "Neighbors BE CloseBase";
    begin
        S.Init('');
        Check(Format(P.RunModal()) + ' ' + S.Trace(), Format(Action::OK) + ' q;eq;');
    end;

    [ModalPageHandler]
    procedure CloseExtHandler(var P: TestPage "Neighbors BE CloseBase")
    begin
        P.OK().Invoke();
    end;

    // The three clean passes come first: main flags every test after the first one it does not run.
    [Test]
    procedure InsertBareOnly()
    var
        P: TestPage "Neighbors BE Only";
    begin
        Start('');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
    end;

    [Test]
    procedure ModifyBareOnly()
    var
        P: TestPage "Neighbors BE Only";
    begin
        Start('');
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
    end;

    [Test]
    procedure NamedAssignedFirst()
    var
        P: TestPage "Neighbors BE TopAssign";
    begin
        Start('');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
        Check(S.Trace(), Format(true) + ';');
    end;

    [Test]
    procedure InsertBareBesideValueExit()
    var
        P: TestPage "Neighbors BE Value";
    begin
        Start('bare');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
    end;

    [Test]
    procedure ModifyBareBesideValueExit()
    var
        P: TestPage "Neighbors BE Value";
    begin
        Start('bare');
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
    end;

    [Test]
    procedure InsertBareExtensionBesideValueExit()
    var
        P: TestPage "Neighbors BE ExtBase";
    begin
        Start('bare');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
    end;

    [Test]
    procedure NamedReadExtension()
    var
        P: TestPage "Neighbors BE ReadBase";
    begin
        Start('');
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
        Check(S.Trace(), Format(true) + ';');
    end;

    [Test]
    procedure NamedReadInsert()
    begin
        Named('read', Format(true) + ';');
    end;

    [Test]
    procedure NamedReadModify()
    var
        P: TestPage "Neighbors BE Named";
    begin
        Start('read');
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
        Check(S.Trace(), 'm;' + Format(true) + ';');
    end;

    [Test]
    procedure NamedAssignmentNotRun()
    begin
        Named('untaken', '');
    end;

    [Test]
    procedure NamedAssignmentRun()
    begin
        Named('taken', '');
    end;

    [Test]
    procedure NamedSelfAssign()
    begin
        Named('self', '');
    end;

    [Test]
    procedure NamedPassedByVar()
    begin
        Named('var', Format(true) + ';');
    end;

    [Test]
    procedure NamedExitWithItself()
    begin
        Named('exitread', '');
    end;

    [Test]
    procedure NamedNegatedVetoes()
    begin
        Vetoed('not');
    end;

    [Test]
    procedure NamedClearedVetoes()
    begin
        Vetoed('clear');
    end;

    [Test]
    procedure NamedNegatedInsertVetoes()
    var
        P: TestPage "Neighbors BE Named";
    begin
        Start('not');
        Commit();
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        NotInserted();
    end;

    [Test]
    procedure NamedNegatedInExtensionVetoes()
    var
        P: TestPage "Neighbors BE ReadBase";
    begin
        Start('not');
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Close();
        Saved('a');
    end;

    [Test]
    procedure NamedNegatedInExtensionInsertVetoes()
    var
        P: TestPage "Neighbors BE ReadBase";
    begin
        Start('not');
        Commit();
        P.OpenNew();
        P.Id.SetValue(1);
        asserterror P.Name.SetValue('b');
        NotInserted();
    end;

    local procedure NotInserted()
    var
        Row: Record "Neighbors BE Row";
    begin
        if StrPos(GetLastErrorText(), 'The view is filtered') = 0 then
            Error('got <%1>', GetLastErrorText());
        Check(Format(Row.Count()), '0');
    end;

    local procedure Vetoed(Mode: Text)
    var
        P: TestPage "Neighbors BE Named";
    begin
        Start(Mode);
        Seed();
        P.OpenEdit();
        P.Name.SetValue('b');
        P.Close();
        Saved('a');
    end;

    local procedure Named(Mode: Text; Trace: Text)
    var
        P: TestPage "Neighbors BE Named";
    begin
        Start(Mode);
        P.OpenNew();
        P.Id.SetValue(1);
        P.Name.SetValue('b');
        P.Close();
        Saved('b');
        // OnModifyRecord runs too, after the insert.
        Check(S.Trace(), 'i;' + Trace + 'm;' + Trace);
    end;

    local procedure Start(Mode: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.DeleteAll();
        S.Init(Mode);
    end;

    local procedure Seed()
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.Id := 1;
        Row.Name := 'a';
        Row.Insert();
    end;

    local procedure Saved(Name: Text)
    var
        Row: Record "Neighbors BE Row";
    begin
        Row.Get(1);
        Check(Row.Name, Name);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1> want <%2>', Got, Want);
    end;
}
