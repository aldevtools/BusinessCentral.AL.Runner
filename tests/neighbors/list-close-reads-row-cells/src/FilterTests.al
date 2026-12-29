// A Worksheet after a test filter empties or keeps its view (BC 28.5, standalone app of review round 2).
codeunit 78478 "CRD Filter Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";

    [Test]
    procedure Filter_P_View_N_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('next1', Format(P.Next()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; next1=Yes; log1=GB GB CB; at1=B; next2=Yes; log2=N C; at2=; next3=No; log3=; at3=; close=Q X');
    end;

    [Test]
    procedure Filter_P_View_N_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('first1', Format(P.First()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; first1=Yes; log1=; at1=A; next2=Yes; log2=GB GB CB; at2=B; next3=Yes; log3=N C; at3=; close=Q X');
    end;

    [Test]
    procedure Filter_P_View_N_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('previous1', Format(P.Previous()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; previous1=No; log1=; at1=A; next2=Yes; log2=GB GB CB; at2=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_N_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_Emp_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; next2=No; log2=; at2=Z; next3=No; log3=; at3=Z; next4=No; log4=; at4=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_P_View_Emp_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('first2', Format(P.First()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; first2=No; log2=; at2=Z; next3=No; log3=; at3=Z; next4=No; log4=; at4=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_P_View_Emp_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('previous2', Format(P.Previous()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; previous2=No; log2=; at2=Z; next3=No; log3=; at3=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_P_View_Emp_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_P_View_EmpOff_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; next3=Yes; log3=GB GB CB; at3=B; next4=Yes; log4=N C; at4=; next5=No; log5=; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_P_View_EmpOff_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; first3=Yes; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; next5=Yes; log5=N C; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_P_View_EmpOff_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; previous3=No; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_EmpOff_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_Rows_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; next2=Yes; log2=N CB; at2=B; next3=No; log3=; at3=B; next4=No; log4=; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_Rows_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('first2', Format(P.First()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; first2=Yes; log2=; at2=B; next3=Yes; log3=N CB; at3=B; next4=No; log4=; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_Rows_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('previous2', Format(P.Previous()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; previous2=No; log2=; at2=B; next3=Yes; log3=N CB; at3=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_Rows_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_RowsOff_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; next3=Yes; log3=GB GB CB; at3=B; next4=Yes; log4=N C; at4=; next5=No; log5=; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_P_View_RowsOff_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; first3=Yes; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; next5=Yes; log5=N C; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_P_View_RowsOff_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; previous3=No; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_P_View_RowsOff_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_EmpRows_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; next3=Yes; log3=N CA; at3=A; next4=No; log4=; at4=A; next5=No; log5=; at5=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_EmpRows_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; first3=Yes; log3=; at3=A; next4=Yes; log4=N CA; at4=A; next5=No; log5=; at5=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_EmpRows_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; previous3=No; log3=; at3=A; next4=Yes; log4=N CA; at4=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_EmpRows_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; close=QA XA');
    end;

    [Test]
    procedure Filter_P_View_EmpEmp_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; next3=No; log3=; at3=Y; next4=No; log4=; at4=Y; next5=No; log5=; at5=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_P_View_EmpEmp_First()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; first3=No; log3=; at3=Y; next4=No; log4=; at4=Y; next5=No; log5=; at5=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_P_View_EmpEmp_Prev()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; previous3=No; log3=; at3=Y; next4=No; log4=; at4=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_P_View_EmpEmp_Close()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_D_View_N_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('next1', Format(P.Next()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; next1=Yes; log1=GB GB CB; at1=B; next2=Yes; log2=N C; at2=; next3=No; log3=; at3=; close=Q X');
    end;

    [Test]
    procedure Filter_D_View_N_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('first1', Format(P.First()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; first1=Yes; log1=; at1=A; next2=Yes; log2=GB GB CB; at2=B; next3=Yes; log3=N C; at3=; close=Q X');
    end;

    [Test]
    procedure Filter_D_View_N_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('previous1', Format(P.Previous()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; previous1=No; log1=; at1=A; next2=Yes; log2=GB GB CB; at2=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_N_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_Emp_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; next2=No; log2=; at2=Z; next3=No; log3=; at3=Z; next4=No; log4=; at4=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_D_View_Emp_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('first2', Format(P.First()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; first2=No; log2=; at2=Z; next3=No; log3=; at3=Z; next4=No; log4=; at4=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_D_View_Emp_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('previous2', Format(P.Previous()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; previous2=No; log2=; at2=Z; next3=No; log3=; at3=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_D_View_Emp_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_D_View_EmpOff_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; next3=Yes; log3=GB GB CB; at3=B; next4=Yes; log4=N C; at4=; next5=No; log5=; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_D_View_EmpOff_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; first3=Yes; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; next5=Yes; log5=N C; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_D_View_EmpOff_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; previous3=No; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_EmpOff_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_Rows_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; next2=Yes; log2=N CB; at2=B; next3=No; log3=; at3=B; next4=No; log4=; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_Rows_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('first2', Format(P.First()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; first2=Yes; log2=; at2=B; next3=Yes; log3=N CB; at3=B; next4=No; log4=; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_Rows_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('previous2', Format(P.Previous()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; previous2=No; log2=; at2=B; next3=Yes; log3=N CB; at3=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_Rows_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_RowsOff_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; next3=Yes; log3=GB GB CB; at3=B; next4=Yes; log4=N C; at4=; next5=No; log5=; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_D_View_RowsOff_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; first3=Yes; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; next5=Yes; log5=N C; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_D_View_RowsOff_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; previous3=No; log3=; at3=A; next4=Yes; log4=GB GB CB; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_D_View_RowsOff_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; set2=GA GB GA GA CA; at2=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_EmpRows_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; next3=Yes; log3=N CA; at3=A; next4=No; log4=; at4=A; next5=No; log5=; at5=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_EmpRows_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; first3=Yes; log3=; at3=A; next4=Yes; log4=N CA; at4=A; next5=No; log5=; at5=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_EmpRows_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; previous3=No; log3=; at3=A; next4=Yes; log4=N CA; at4=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_EmpRows_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'A');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GA CA; at2=A; close=QA XA');
    end;

    [Test]
    procedure Filter_D_View_EmpEmp_Next()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; next3=No; log3=; at3=Y; next4=No; log4=; at4=Y; next5=No; log5=; at5=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_D_View_EmpEmp_First()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('first3', Format(P.First()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; first3=No; log3=; at3=Y; next4=No; log4=; at4=Y; next5=No; log5=; at5=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_D_View_EmpEmp_Prev()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('previous3', Format(P.Previous()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; previous3=No; log3=; at3=Y; next4=No; log4=; at4=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_D_View_EmpEmp_Close()
    var
        P: TestPage "CRD FSheet Delayed";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", 'Y');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=N CY N CY; at2=Y; close=QY XY');
    end;

    [Test]
    procedure Filter_I_View_N_Next()
    var
        P: TestPage "CRD FSheet NoIns";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('next1', Format(P.Next()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; next1=Yes; log1=GB GB CB; at1=B; next2=No; log2=; at2=B; next3=No; log3=; at3=B; close=QB XB');
    end;

    [Test]
    procedure Filter_I_View_Rows_Next()
    var
        P: TestPage "CRD FSheet NoIns";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'B');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=GB GB CB; at1=B; next2=No; log2=; at2=B; next3=No; log3=; at3=B; next4=No; log4=; at4=B; close=QB XB');
    end;

    [Test]
    procedure Filter_E_View_N_Next()
    var
        P: TestPage "CRD FSheet NoEdit";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        Observer.Observe('next1', Format(P.Next()));
        Observer.Observe('log1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; next1=Yes; log1=GB GB CB; at1=B; next2=No; log2=; at2=B; next3=No; log3=; at3=B; close=QB XB');
    end;

    [Test]
    procedure Filter_E_View_Emp_Next()
    var
        P: TestPage "CRD FSheet NoEdit";
    begin
        Seed();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=; at1=; next2=No; log2=; at2=; next3=No; log3=; at3=; next4=No; log4=; at4=; close=QZ XZ');
    end;

    [Test]
    procedure Filter_P_Edit_Emp_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; next2=No; log2=; at2=Z; next3=No; log3=; at3=Z; next4=No; log4=; at4=Z; close=QZ XZ');
    end;

    [Test]
    procedure Filter_P_Edit_EmpOff_Next()
    var
        P: TestPage "CRD FSheet";
    begin
        Seed();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        P.Filter.SetFilter("No.", '');
        Observer.Observe('set2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        Observer.Observe('next5', Format(P.Next()));
        Observer.Observe('log5', Log.Take());
        Observer.Observe('at5', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ N CZ; at1=Z; set2=GA GB GA GA CA; at2=A; next3=Yes; log3=GB GB CB; at3=B; next4=Yes; log4=N C; at4=; next5=No; log5=; at5=; close=Q X');
    end;

    [Test]
    procedure Filter_I_Edit_Emp_Next()
    var
        P: TestPage "CRD FSheet NoIns";
    begin
        Seed();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=N CZ; at1=; next2=No; log2=; at2=; next3=No; log3=; at3=; next4=No; log4=; at4=; close=QZ XZ');
    end;

    [Test]
    procedure Filter_E_Edit_Emp_Next()
    var
        P: TestPage "CRD FSheet NoEdit";
    begin
        Seed();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('at0', P."No.".Value());
        P.Filter.SetFilter("No.", 'Z');
        Observer.Observe('set1', Log.Take());
        Observer.Observe('at1', P."No.".Value());
        Observer.Observe('next2', Format(P.Next()));
        Observer.Observe('log2', Log.Take());
        Observer.Observe('at2', P."No.".Value());
        Observer.Observe('next3', Format(P.Next()));
        Observer.Observe('log3', Log.Take());
        Observer.Observe('at3', P."No.".Value());
        Observer.Observe('next4', Format(P.Next()));
        Observer.Observe('log4', Log.Take());
        Observer.Observe('at4', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA GA CA; at0=A; set1=; at1=; next2=No; log2=; at2=; next3=No; log3=; at3=; next4=No; log4=; at4=; close=QZ XZ');
    end;

    local procedure Seed()
    begin
        Observer.Discard();
        Row.DeleteAll();
        AddRow('A');
        AddRow('B');
        Log.Take();
    end;

    local procedure AddRow(No: Code[10])
    begin
        Row.Init();
        Row."No." := No;
        Row.Insert();
    end;
}
