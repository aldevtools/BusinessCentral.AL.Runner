codeunit 79910 "CSN Tests"
{
    Subtype = Test;

    local procedure Obs(T: Text)
    begin
        Error('OBS[%1]', T);
    end;

    [Test]
    procedure TableNo_TempOnly_Unshared()
    var
        Owner: Codeunit "CSN Table No Owner";
    begin
        Obs(Owner.FillAndClear(false));
    end;

    [Test]
    procedure TableNo_TempOnly_OuterHolder()
    var
        Owner: Codeunit "CSN Table No Owner";
        Outer: Codeunit "CSN Store";
        S: Text;
    begin
        Owner.Share(Outer);
        S := Owner.FillAndClear(false);
        Obs(S + ' outer=' + Format(Outer.Rows()));
    end;

    [Test]
    procedure TableNo_TempOnly_OnRun()
    var
        Row: Record "CSN Row";
        Owner: Codeunit "CSN Table No Owner";
    begin
        Owner.Run(Row);
        Obs(Format(Row.No));
    end;

    [Test]
    procedure TableNo_Bound_OuterHolder()
    var
        Owner: Codeunit "CSN Table No Owner";
        Outer: Codeunit "CSN Store";
        S: Text;
    begin
        Owner.Share(Outer);
        S := Owner.FillAndClear(true);
        Obs(S);
    end;

    [Test]
    procedure Plain_TempTableSharedByRecord()
    var
        Owner: Codeunit "CSN Owner";
    begin
        Obs(Owner.TempShared());
    end;

    [Test]
    procedure Plain_UnmeasuredGlobalKind_Shared()
    var
        Owner: Codeunit "CSN Owner";
        Outer: Codeunit "CSN Byte Store";
    begin
        Obs(Owner.UnknownKind(Outer));
    end;

    [Test]
    procedure Report_ClearAllOnEveryRow()
    var
        Row: Record "CSN Row";
    begin
        Row.No := 1;
        Row.Insert();
        Row.No := 2;
        Row.Insert();
        Report.Run(Report::"CSN Every Row");
        Obs('ran');
    end;
}
