// The tests that a run refuses (main's one) run in a codeunit of its own that sorts last: a refused test taints the tests after it on main
// ("ran after refused step"), which would show every later row as a difference.
codeunit 51790 "NXV Tests Z"
{
    Subtype = Test;

    var
        Log: Codeunit "NXV Log";

    [Test]
    procedure Modify_CopyOutRead_Temp()
    var
        R: Record "NXV Row" temporary;
    begin
        Seed(R);
        Log.Reset('cuvalread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'c x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Modify_PageRunModalOut()
    var
        R: Record "NXV Row";
        B: Record "NXV Row";
    begin
        Seed(R);
        B.K := 'B';
        B.V := 'bee';
        B.Insert();
        Log.Reset('runmodal');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'mh=bee ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NXV Card")
    begin
        Log.Add('mh=' + P.V.Value);
    end;

    [Test]
    procedure Modify_ExtOwnTriggerCopyOut()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('ext');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'EB! x=buf ; c x=xch ; EA! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AddRecordRefPlain()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('addrecrefplain');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'rrp VERSION(1) SORTING(Field1) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AddFieldPlain()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('addfieldplain');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'afp VERSION(1) SORTING(Field1) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_FilterViewsAfter()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('fafter');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'post VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) | VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) | VERSION(1) SORTING(Field1) WHERE(Field2=1(a)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_FilterAssignDropsFilter()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('fassign');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'asg VERSION(1) SORTING(Field1) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_FilterCopyKeepsFilter()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('fcopy');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'cpy VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Delete_SameAppExtProcRead()
    var
        R: Record "NXV Five";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('');
        R.V := 'buf';
        R.Delete(true);
        if Log.Dump() <> 'e x=buf ; b' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AddRecordRef()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('addrecref');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'rr VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AddField()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('addfield');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'af VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_WriteNamedAddRecordRef()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('wrr');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'rr VERSION(1) SORTING(Field1) ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_WriteNamedAddField()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('waf');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'af VERSION(1) SORTING(Field1) WHERE(Field2=1(a)) ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_WriteNamedViewsAfter()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('wafter');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'post VERSION(1) SORTING(Field1) | VERSION(1) SORTING(Field1) | VERSION(1) SORTING(Field1) WHERE(Field2=1(a)) ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
