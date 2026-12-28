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
        P.LookupMode(true);
        Check(Format(P.RunModal()) + ' ' + S.Trace(), Format(Action::LookupOK) + ' q;');
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure CloseBareInIf()
    var
        P: Page "Neighbors BE Close";
    begin
        S.Init('ifbare');
        P.LookupMode(true);
        Check(Format(P.RunModal()) + ' ' + S.Trace(), Format(Action::LookupOK) + ' q;');
    end;

    [Test]
    [HandlerFunctions('CloseHandler')]
    procedure CloseFalseStays()
    var
        P: Page "Neighbors BE Close";
        A: Action;
    begin
        S.Init('false');
        P.LookupMode(true);
        A := P.RunModal();
        if A = Action::LookupOK then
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
        P.LookupMode(true);
        Check(Format(P.RunModal()) + ' ' + S.Trace(), Format(Action::LookupOK) + ' eq;');
    end;

    [ModalPageHandler]
    procedure CloseExtHandler(var P: TestPage "Neighbors BE CloseBase")
    begin
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ReportHandler')]
    procedure CloseBareRequestPage()
    begin
        S.Init('');
        Report.RunModal(Report::"Neighbors BE Report", true);
        Check(S.Trace(), 'q;pre;');
    end;

    [RequestPageHandler]
    procedure ReportHandler(var R: TestRequestPage "Neighbors BE Report")
    begin
        R.OK().Invoke();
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
        Named('read', 'i;' + Format(true) + ';');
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
        Named('untaken', 'i;');
    end;

    [Test]
    procedure NamedAssignmentRun()
    begin
        Named('taken', 'i;');
    end;

    [Test]
    procedure NamedSelfAssign()
    begin
        Named('self', 'i;');
    end;

    [Test]
    procedure NamedPassedByVar()
    begin
        Named('var', 'i;' + Format(true) + ';');
    end;

    [Test]
    procedure NamedExitWithItself()
    begin
        Named('exitread', 'i;');
    end;

    [Test]
    procedure NamedNegatedVetoes()
    begin
        Named('not', 'i;');
    end;

    [Test]
    procedure NamedClearedVetoes()
    begin
        Named('clear', 'i;');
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
        Check(S.Trace(), Trace);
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
