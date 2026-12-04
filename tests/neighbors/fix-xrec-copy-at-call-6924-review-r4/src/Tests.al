codeunit 52938 "RV4 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV4 Log";

    // Clean tables, each with the row OLD (V 'sto') inserted by another variable; the log is off.
    local procedure Start()
    var
        P: Record "RV4 Plain";
        Q: Record "RV4 Quiet";
    begin
        Log.Reset('', '', 0);
        P.DeleteAll(false);
        P.Init();
        P.K := 'OLD';
        P.V := 'sto';
        P.Insert(false);
        Q.DeleteAll(false);
        Q.Init();
        Q.K := 'OLD';
        Q.V := 'sto';
        Q.Insert(false);
    end;

    // Insert(true) of NEW (Pos 'T.I') or Delete(true) of OLD (Pos 'T.D') on "RV4 Plain" in mode 'flt' with act Act.
    local procedure RunFltPlain(Pos: Text; Act: Integer): Text
    var
        Row: Record "RV4 Plain";
    begin
        Start();
        Log.Reset('flt', Pos, Act);
        if Pos = 'T.I' then begin
            Row.Init();
            Row.K := 'NEW';
            Row.V := 'buf';
            Row.Insert(true);
        end else begin
            Row.Get('OLD');
            Row.V := 'buf';
            Row.Delete(true);
        end;
        exit(Log.Dump());
    end;

    // The same on "RV4 Quiet".
    local procedure RunFltQuiet(Pos: Text; Act: Integer): Text
    var
        Row: Record "RV4 Quiet";
    begin
        Start();
        Log.Reset('flt', Pos, Act);
        if Pos = 'T.I' then begin
            Row.Init();
            Row.K := 'NEW';
            Row.V := 'buf';
            Row.Insert(true);
        end else begin
            Row.Get('OLD');
            Row.V := 'buf';
            Row.Delete(true);
        end;
        exit(Log.Dump());
    end;

    // Modify(true) of OLD (V 'buf' in the buffer) on "RV4 Plain" in mode 'fg' with shape Shape (RunFg of XRecCallShapesTests.al).
    local procedure RunFgPlain(Shape: Integer): Text
    var
        Row: Record "RV4 Plain";
    begin
        Start();
        Row.Get('OLD');
        Row.V := 'buf';
        if Shape in [4, 5] then begin
            Row.SetRange(V, 'a');
            Row.FilterGroup(2);
            Row.SetRange(V, 'b');
            if Shape = 5 then
                Row.FilterGroup(0);
        end;
        if Shape = 6 then
            Row.SetRange(V, 'b');
        Log.Reset('fg', 'T.M', Shape);
        Row.Modify(true);
        Log.Add('C=' + Row.GetFilters() + ' CG=' + Format(Row.FilterGroup()));
        exit(Log.Dump());
    end;

    [Test]
    procedure Plain_Fg_TabM_Shape1()
    var
        Got: Text;
    begin
        Got := RunFgPlain(1);
        if Got <> 'X=V: b XG=2 XV=b R=V: b RG=2 RV=b ; X0=V: a XG=0 XV=a R=V: a RG=0 RV=a ; P=OLD/buf V: a ; C=V: a CG=0' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Fg_TabM_Shape2()
    var
        Got: Text;
    begin
        Got := RunFgPlain(2);
        if Got <> 'X=V: a XG=0 XV=a R=V: a RG=0 RV=a ; P=OLD/buf V: a ; C=V: a CG=0' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Fg_TabM_Shape3()
    var
        Got: Text;
    begin
        Got := RunFgPlain(3);
        if Got <> 'X=V: b XG=0 XV=b R=V: b RG=0 RV=b ; P=OLD/buf V: b ; C=V: b CG=0' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Fg_TabM_Shape4()
    var
        Got: Text;
    begin
        Got := RunFgPlain(4);
        if Got <> 'X=V: b XG=2 XV=b R=V: b RG=2 RV=b ; X0=V: a XG=0 XV=a R=V: a RG=0 RV=a ; P=OLD/buf V: a ; C=V: a CG=0' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Fg_TabM_Shape5()
    var
        Got: Text;
    begin
        Got := RunFgPlain(5);
        if Got <> 'X=V: a XG=0 XV=a R=V: a RG=0 RV=a ; P=OLD/buf V: a ; C=V: a CG=0' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Fg_TabM_Shape6()
    var
        Got: Text;
    begin
        Got := RunFgPlain(6);
        if Got <> 'X=V: b XG=0 XV=b R=V: b RG=0 RV=b ; P=OLD/buf V: b ; C=V: b CG=0' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Flt_TabI_SetCurrentKey()
    var
        Got: Text;
    begin
        Got := RunFltPlain('T.I', 1);
        if Got <> 'F1=V: a ; F2=V: b ; X=NEW/buf ; P=NEW/buf V: b' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Flt_TabI_FilterGroup2()
    var
        Got: Text;
    begin
        Got := RunFltPlain('T.I', 7);
        if Got <> 'F1=V: a ; F2=V: b ; R2=V: b ; G2 x=2 r=2 ; F0=V: a ; R0=V: a ; G0 x=0 r=0 ; X=NEW/buf ; P=NEW/buf V: a' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Flt_TabD_SetCurrentKey()
    var
        Got: Text;
    begin
        Got := RunFltPlain('T.D', 1);
        if Got <> 'F1=V: a ; F2=V: b ; X=OLD/buf ; P=OLD/buf V: b' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Flt_TabD_FilterGroup2()
    var
        Got: Text;
    begin
        Got := RunFltPlain('T.D', 7);
        if Got <> 'F1=V: a ; F2=V: b ; R2=V: b ; G2 x=2 r=2 ; F0=V: a ; R0=V: a ; G0 x=0 r=0 ; X=OLD/buf ; P=OLD/buf V: a' then
            Error('%1', Got);
    end;

    [Test]
    procedure Quiet_Flt_TabI_SetCurrentKey()
    var
        Got: Text;
    begin
        Got := RunFltQuiet('T.I', 1);
        if Got <> 'F1=V: a ; F2=V: b ; X=NEW/buf ; P=NEW/buf V: b' then
            Error('%1', Got);
    end;

    [Test]
    procedure Quiet_Flt_TabI_FilterGroup2()
    var
        Got: Text;
    begin
        Got := RunFltQuiet('T.I', 7);
        if Got <> 'F1=V: a ; F2=V: b ; R2=V: b ; G2 x=2 r=2 ; F0=V: a ; R0=V: a ; G0 x=0 r=0 ; X=NEW/buf ; P=NEW/buf V: a' then
            Error('%1', Got);
    end;

    [Test]
    procedure Quiet_Flt_TabD_SetCurrentKey()
    var
        Got: Text;
    begin
        Got := RunFltQuiet('T.D', 1);
        if Got <> 'F1=V: a ; F2=V: b ; X=OLD/buf ; P=OLD/buf V: b' then
            Error('%1', Got);
    end;

    [Test]
    procedure Quiet_Flt_TabD_FilterGroup2()
    var
        Got: Text;
    begin
        Got := RunFltQuiet('T.D', 7);
        if Got <> 'F1=V: a ; F2=V: b ; R2=V: b ; G2 x=2 r=2 ; F0=V: a ; R0=V: a ; G0 x=0 r=0 ; X=OLD/buf ; P=OLD/buf V: a' then
            Error('%1', Got);
    end;
}
