// Validate statements in a codeunit's routine on a local record of a codeunit: the cells of corpus PR 2060, and the
// code that runs such a statement (a subscriber, a handler), which is not gated.
codeunit 50870 "BVC Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVC Log";

    local procedure Seed(Mode: Integer)
    var
        R: Record "BVC Row";
        S: Record "BVC Src";
    begin
        R.DeleteAll();
        S.DeleteAll();
        R.Id := 1;
        R.Name := 'A';
        R.Kind := 1;
        R.Insert();
        R.Id := 2;
        R.Name := 'B';
        R.Kind := 2;
        R.Insert();
        R.Id := 3;
        R.Name := 'C';
        R.Kind := 1;
        R.Insert();
        Log.Take();
        Log.SetMode(Mode);
    end;

    local procedure Check(Got: Text)
    begin
        if Got <> 'f={} n=3 key=Id asc=Yes grp=0' then
            Error('got %1', Got);
    end;

    // Runs on every version and on main: no Validate statement, so the app compares one test on BC 27 and 28, where the gate keeps main.
    [Test]
    procedure SeedOnly_NoValidate()
    begin
        Seed(0);
    end;

    [Test]
    procedure HelperCodeunit_FailedFindInit()
    var
        Helper: Codeunit "BVC Helper";
    begin
        Seed(0);
        Helper.Create('New');
        Check(Log.Take());
    end;

    [Test]
    procedure SecondHelperProcedure()
    var
        Helper: Codeunit "BVC Helper";
    begin
        Seed(0);
        Helper.Via('New');
        Check(Log.Take());
    end;

    [Test]
    procedure TestMethod_FailedFindInit()
    var
        R: Record "BVC Row";
    begin
        Seed(0);
        R.SetRange(Name, 'New');
        if R.FindFirst() then
            Error('unexpected row');
        R.Init();
        R.Validate(Name, 'New');
        Check(Log.Take());
    end;

    [Test]
    procedure OnAfterInsertEventSubscriber()
    var
        S: Record "BVC Src";
    begin
        Seed(1);
        S.Id := 1;
        S.Insert(true);
        Check(Log.Take());
    end;

    [Test]
    procedure OnAfterModifyEventSubscriber()
    var
        S: Record "BVC Src";
    begin
        Seed(2);
        S.Id := 1;
        S.Insert(false);
        S.Modify(true);
        Check(Log.Take());
    end;

    [Test]
    procedure HelperFilterGroup2()
    var
        Helper: Codeunit "BVC Helper";
    begin
        Seed(0);
        Helper.CreateInGroup2('New');
        Check(Log.Take());
    end;

    [Test]
    [HandlerFunctions('ValidateInHandler')]
    procedure ValidateInModalPageHandler()
    begin
        Seed(0);
        Page.RunModal(Page::"BVC Srcs");
        Check(Log.Take());
    end;

    [ModalPageHandler]
    procedure ValidateInHandler(var P: TestPage "BVC Srcs")
    var
        R: Record "BVC Row";
    begin
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Validate(Name, 'X');
        P.OK().Invoke();
    end;
}
