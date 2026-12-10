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

    // Insert(true) of NEW (Pos 'T.I'), Modify(true) (Pos 'T.M', "RV4 Plain" only) or Delete(true) of OLD (Pos 'T.D') in mode 'xw':
    // the trigger sets xRec's own filter and MarkedOnly (corpus PR 1938 XRecCallShapesLayoutTests.al RunXw); then the caller's view.
    // BC shares one view both ways; this PR keeps main's answer (xRec's own view apart), so main and head fail alike (runner issue 10324).
    local procedure RunXw(Quiet: Boolean; Pos: Text): Text
    var
        P: Record "RV4 Plain";
        Q: Record "RV4 Quiet";
    begin
        Start();
        Log.Reset('xw', Pos, 0);
        if Quiet then begin
            if Pos = 'T.I' then begin
                Q.Init();
                Q.K := 'NEW';
                Q.V := 'buf';
                Q.Insert(true);
            end else begin
                Q.Get('OLD');
                Q.V := 'buf';
                Q.Delete(true);
            end;
            Log.Add('C=' + Q.GetFilters() + ' CM=' + Format(Q.MarkedOnly()));
        end else begin
            case Pos of
                'T.I':
                    begin
                        P.Init();
                        P.K := 'NEW';
                        P.V := 'buf';
                        P.Insert(true);
                    end;
                'T.M':
                    begin
                        P.Get('OLD');
                        P.V := 'buf';
                        P.Modify(true);
                    end;
                'T.D':
                    begin
                        P.Get('OLD');
                        P.V := 'buf';
                        P.Delete(true);
                    end;
            end;
            Log.Add('C=' + P.GetFilters() + ' CM=' + Format(P.MarkedOnly()));
        end;
        exit(Log.Dump());
    end;

    [Test]
    procedure Plain_Xw_TabI()
    var
        Got: Text;
    begin
        Got := RunXw(false, 'T.I');
        if Got <> 'W x=V: x r=V: x ; B x=V: b r=V: b ; M x=Yes r=Yes ; C=Marked: Yes, V: b CM=Yes' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Xw_TabM()
    var
        Got: Text;
    begin
        Got := RunXw(false, 'T.M');
        if Got <> 'W x=V: x r=V: x ; B x=V: b r=V: b ; M x=Yes r=Yes ; C=Marked: Yes, V: b CM=Yes' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Xw_TabD()
    var
        Got: Text;
    begin
        Got := RunXw(false, 'T.D');
        if Got <> 'W x=V: x r=V: x ; B x=V: b r=V: b ; M x=Yes r=Yes ; C=Marked: Yes, V: b CM=Yes' then
            Error('%1', Got);
    end;

    [Test]
    procedure Quiet_Xw_TabI()
    var
        Got: Text;
    begin
        Got := RunXw(true, 'T.I');
        if Got <> 'W x=V: x r=V: x ; B x=V: b r=V: b ; M x=Yes r=Yes ; C=Marked: Yes, V: b CM=Yes' then
            Error('%1', Got);
    end;

    [Test]
    procedure Quiet_Xw_TabD()
    var
        Got: Text;
    begin
        Got := RunXw(true, 'T.D');
        if Got <> 'W x=V: x r=V: x ; B x=V: b r=V: b ; M x=Yes r=Yes ; C=Marked: Yes, V: b CM=Yes' then
            Error('%1', Got);
    end;

    // Review round 5 of PR 10280: in mode 'xr' a trigger of "RV4 Plain" writes xRec's own view, then Rec's, then xRec's
    // back to the view it had before (act 1: SetRange / SetRange / SetRange(V); act 2: FilterGroup(2) / SetRange /
    // FilterGroup(0)). No corpus cell measures these orders; the expected text is main's answer (xRec keeps its own view
    // once its code set it). BC shares one view both ways (runner issue 10324).
    local procedure RunXr(Pos: Text; Act: Integer): Text
    var
        P: Record "RV4 Plain";
    begin
        Start();
        Log.Reset('xr', Pos, Act);
        if Pos = 'T.I' then begin
            P.Init();
            P.K := 'NEW';
            P.V := 'buf';
            P.Insert(true);
        end else begin
            P.Get('OLD');
            P.V := 'buf';
            P.Modify(true);
        end;
        exit(Log.Dump());
    end;

    [Test]
    procedure Plain_Xr_TabM_SetClear()
    var
        Got: Text;
    begin
        Got := RunXr('T.M', 1);
        if Got <> 'x= xg=0 r=V: b' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Xr_TabI_SetClear()
    var
        Got: Text;
    begin
        Got := RunXr('T.I', 1);
        if Got <> 'x= xg=0 r=V: b' then
            Error('%1', Got);
    end;

    [Test]
    procedure Plain_Xr_TabM_GroupBack()
    var
        Got: Text;
    begin
        Got := RunXr('T.M', 2);
        if Got <> 'x= xg=0 r=V: b' then
            Error('%1', Got);
    end;
}
