codeunit 98990 "H8 U Cells"
{
    var
        Log: Codeunit "H8 State Log";
        Out: Text;
        Name: Text;

    [TryFunction]
    local procedure TryOp(var Rep: Report "H8 K1"; K: Text)
    var
        Blob: Record "H8 Row" temporary;
        Int: Record Integer;
        Ref: RecordRef;
        O: OutStream;
        S: Text;
        B: Boolean;
    begin
        Blob.Data.CreateOutStream(O);
        case K of
            'M':
                Rep.RunModal();
            'E':
                Rep.Execute('');
            'n':
                Rep.Run();
            'S':
                begin
                    Int.SetRange(Number, 1);
                    Rep.SetTableView(Int);
                end;
            'H':
                begin
                    B := Rep.SaveAs('', ReportFormat::Html, O);
                    Out += Format(B);
                end;
            'F':
                begin
                    B := Rep.SaveAsPdf('h8-u.pdf');
                    Out += Format(B);
                end;
            'G':
                begin
                    B := Rep.SaveAs(Params(), ReportFormat::Pdf, O);
                    Out += Format(B);
                end;
            'R':
                begin
                    Ref.Open(Database::Integer);
                    Rep.Execute('', Ref);
                end;
            'V':
                begin
                    Ref.Open(Database::Integer);
                    B := Rep.SaveAs('', ReportFormat::Pdf, O, Ref);
                    Out += Format(B);
                end;
            'g':
                Out += Format(Rep.UseRequestPage());
            'a':
                begin
                    Rep.FormatRegion := 'de-DE';
                    Out += Rep.FormatRegion;
                end;
            'z':
                begin
                    ClearAll();
                    Rep.Run();
                end;
            's':
                Report.Run(Report::"H8 K1", false);
            't':
                begin
                    B := Report.SaveAs(Report::"H8 K1", '', ReportFormat::Pdf, O);
                    Out += Format(B);
                end;
            'p':
                Out += Rep.F();
        end;
    end;

    local procedure Params(): Text
    begin
        exit('<?xml version="1.0" standalone="yes"?><ReportParameters name="H8 K1" id="98960"><DataItems></DataItems></ReportParameters>');
    end;

    local procedure Step(var Rep: Report "H8 K1"; K: Text)
    begin
        ClearLastError();
        Out += ';' + K + ':';
        if not TryOp(Rep, K) then
            Out += '!' + GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 50);
        Out += '[' + Log.Take() + ']';
    end;

    // First: the state before. q = OnInitReport quits, r = raises then quits in the rerun by SetTableView, x = returns.
    procedure Go(Mode: Text; First: Text; Second: Text)
    var
        Rep: Report "H8 K1";
    begin
        Log.Take();
        Out := '';
        case Mode of
            'q':
                Log.SetMode(2);
            'r':
                begin
                    Log.SetMode(1);
                    Step(Rep, 'E');
                    Log.SetMode(2);
                end;
            'x':
                Log.SetMode(0);
        end;
        Step(Rep, First);
        Log.SetMode(0);
        Step(Rep, Second);
        Step(Rep, 'n');
        Error('OBS %1', Out);
    end;

    // A pending write before the second use.
    procedure Write(Mode: Text; First: Text; Second: Text)
    var
        Rep: Report "H8 K1";
        Row: Record "H8 Row";
    begin
        Log.Take();
        Out := '';
        if Mode = 'q' then
            Log.SetMode(2)
        else
            Log.SetMode(0);
        Step(Rep, First);
        Log.SetMode(0);
        Row."Code" := 'W';
        Row.Insert();
        Step(Rep, Second);
        Step(Rep, 'n');
        Error('OBS %1', Out);
    end;
}

codeunit 98991 "H8 U Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        C: Codeunit "H8 U Cells";

    [Test] procedure qM_F() begin C.Go('q', 'M', 'F') end;
    [Test] procedure qM_G() begin C.Go('q', 'M', 'G') end;
    [Test] procedure qM_R() begin C.Go('q', 'M', 'R') end;
    [Test] procedure qM_V() begin C.Go('q', 'M', 'V') end;
    [Test] procedure qM_get() begin C.Go('q', 'M', 'g') end;
    [Test] procedure qM_a() begin C.Go('q', 'M', 'a') end;
    [Test] procedure qM_z() begin C.Go('q', 'M', 'z') end;
    [Test] procedure qM_s() begin C.Go('q', 'M', 's') end;
    [Test] procedure qM_t() begin C.Go('q', 'M', 't') end;
    [Test] procedure qE_F() begin C.Go('q', 'E', 'F') end;
    [Test] procedure qE_G() begin C.Go('q', 'E', 'G') end;
    [Test] procedure qE_R() begin C.Go('q', 'E', 'R') end;
    [Test] procedure qE_V() begin C.Go('q', 'E', 'V') end;
    [Test] procedure qE_get() begin C.Go('q', 'E', 'g') end;
    [Test] procedure qE_z() begin C.Go('q', 'E', 'z') end;
    [Test] procedure qH_F() begin C.Go('q', 'H', 'F') end;
    [Test] procedure qH_G() begin C.Go('q', 'H', 'G') end;
    [Test] procedure rS_F() begin C.Go('r', 'S', 'F') end;
    [Test] procedure rS_G() begin C.Go('r', 'S', 'G') end;
    [Test] procedure rS_R() begin C.Go('r', 'S', 'R') end;
    [Test] procedure rS_V() begin C.Go('r', 'S', 'V') end;
    [Test] procedure rS_get() begin C.Go('r', 'S', 'g') end;
    [Test] procedure rS_a() begin C.Go('r', 'S', 'a') end;
    [Test] procedure rS_z() begin C.Go('r', 'S', 'z') end;
    [Test] procedure rS_s() begin C.Go('r', 'S', 's') end;
    [Test] procedure rM_F() begin C.Go('r', 'M', 'F') end;
    [Test] procedure rE_G() begin C.Go('r', 'E', 'G') end;
    [Test] procedure xH_F() begin C.Go('x', 'H', 'F') end;
    [Test] procedure xH_G() begin C.Go('x', 'H', 'G') end;
    [Test] procedure xH_R() begin C.Go('x', 'H', 'R') end;
    [Test] procedure xH_V() begin C.Go('x', 'H', 'V') end;
    [Test] procedure xH_get() begin C.Go('x', 'H', 'g') end;
    [Test] procedure xH_a() begin C.Go('x', 'H', 'a') end;
    [Test] procedure xH_z() begin C.Go('x', 'H', 'z') end;
    [Test] procedure xM_F() begin C.Go('x', 'M', 'F') end;
    [Test] procedure xM_G() begin C.Go('x', 'M', 'G') end;
    [Test] procedure xM_R() begin C.Go('x', 'M', 'R') end;
    [Test] procedure xM_get() begin C.Go('x', 'M', 'g') end;
    [Test] procedure xE_F() begin C.Go('x', 'E', 'F') end;
    [Test] procedure xE_V() begin C.Go('x', 'E', 'V') end;
    [Test] procedure xE_get() begin C.Go('x', 'E', 'g') end;
    [Test] procedure xF_H() begin C.Go('x', 'F', 'H') end;
    [Test] procedure xG_H() begin C.Go('x', 'G', 'H') end;
    [Test] procedure xV_H() begin C.Go('x', 'V', 'H') end;
    [Test] procedure xR_H() begin C.Go('x', 'R', 'H') end;
    [Test] procedure wx_M_E() begin C.Write('x', 'p', 'E') end;
    [Test] procedure wx_M_H() begin C.Write('x', 'p', 'H') end;
    [Test] procedure wx_E_H() begin C.Write('x', 'E', 'H') end;
    [Test] procedure wq_E_H() begin C.Write('q', 'E', 'H') end;
    [Test] procedure wq_M_E() begin C.Write('q', 'M', 'E') end;
    [Test] procedure wq_M_F() begin C.Write('q', 'M', 'F') end;
    [Test] procedure wx_E_F() begin C.Write('x', 'E', 'F') end;
}
