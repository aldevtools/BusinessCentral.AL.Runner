// SetView with malformed texts on the receivers and in the places next to the pinned cells. One test codeunit per case, so a
// refusal marks no other case. The expected values are what a local Business Central 28.5 gave, or, for the cases named Same_, what
// main gives (main refuses most of them).
codeunit 50110 "SVM EmptyWhere_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50111 "SVM EmptyWhere_TempRef"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        Ref.Open(Database::"SVM Row", true); H.SeedRef(Ref); Commit(); asserterror begin Ref.SetView('WHERE()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50112 "SVM EmptyWhere_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row" temporary;
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50113 "SVM LowerWhere_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('where()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\where()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50114 "SVM NoKeyword_Integer_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Amount=C1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Amount=C1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50115 "SVM NoKeyword_Caption_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Area=N)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Area=N)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50116 "SVM NoKeyword_Number_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Field2=C1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Field2=C1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50117 "SVM NoKeyword_Range_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row" temporary;
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Customer No.=C1..C3)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Customer No.=C1..C3)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50118 "SVM EmptyName_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row" temporary;
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(=FILTER(X))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(=FILTER(X))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50119 "SVM EmptyName_Const_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(=CONST(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(=CONST(C1))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50120 "SVM OpenParenthesis_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE((Customer No.=FILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code)||4A');
    end;
}

codeunit 50121 "SVM Pair_Number_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Customer No.=FILTER(C1),Field99=FILTER(1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1))|Customer No.: C1|3A');
    end;
}

codeunit 50122 "SVM Three_Unknown_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C),NoSuch=FILTER(X),Amount=FILTER(>0))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Amount=FILTER(>0))|Code: A|B|C, Amount: >0|2A');
    end;
}

codeunit 50123 "SVM Three_Unknown_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Code=FILTER(A|B|C),NoSuch=FILTER(X),Amount=FILTER(>0))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Amount=FILTER(>0))|Code: A|B|C, Amount: >0|2A');
    end;
}

codeunit 50124 "SVM Four_TwoOtherPlaces_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(NoSuch=FILTER(X),Code=FILTER(A|B|C),Other=FILTER(Y),Customer No.=FILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1))|Code: A|B|C, Customer No.: C1|2A');
    end;
}

codeunit 50125 "SVM Three_KeptOption_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C),Status=FILTER(Released),NoSuch=FILTER(X))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Status=FILTER(Released))|Code: A|B|C, Status: Released|0');
    end;
}

codeunit 50126 "SVM DoubleComma_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1),,Amount=FILTER(>0))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1))|Code: A|B|C, Customer No.: C1|2A');
    end;
}

codeunit 50127 "SVM TrailingComma_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1),Amount=FILTER(>0),)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Code=FILTER(A|B|C),Customer No.=FILTER(C1),Amount=FILTER(>0),)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50128 "SVM MissingComma_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C) Customer No.=FILTER(C1),Amount=FILTER(>0))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Code=FILTER(A|B|C) Customer No.=FILTER(C1),Amount=FILTER(>0))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50129 "SVM Try_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row" temporary; Ok: Boolean;
    begin
        H.Seed(Rec); Ok := H.TrySet(Rec, 'WHERE()'); R := Format(Ok) + H.Err(Ok) + H.Obs(Rec);
        H.Is(R, 'NoDB:OkInvalid expression of type: table view.\WHERE()VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50130 "SVM Try_Ref_Pair"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef; Ok: Boolean;
    begin
        H.Seed(Rec); Ref.GetTable(Rec); Ok := H.TrySetRef(Ref, 'WHERE(Customer No.=FILTER(C1),Field99=FILTER(X))'); R := Format(Ok) + H.Err(Ok) + H.ObsRef(Ref);
        H.Is(R, 'YesVERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1))|Customer No.: C1|3A');
    end;
}

codeunit 50131 "SVM TryAroundRun"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ok: Boolean;
    begin
        H.Seed(Rec); Rec.Note := 'WHERE()'; Commit(); Ok := H.TryRun(Rec); R := Format(Ok) + H.Err(Ok) + H.Obs(Rec);
        H.Is(R, 'NoDB:OkInvalid expression of type: table view.\WHERE()VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50132 "SVM Run_Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row" temporary; Ok: Boolean;
    begin
        H.Seed(Rec); Rec.Note := 'WHERE()'; Commit(); Ok := Codeunit.Run(Codeunit::"SVM Run", Rec); R := Format(Ok) + H.Err(Ok) + H.Obs(Rec);
        H.Is(R, 'NoDB:OkInvalid expression of type: table view.\WHERE()VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50133 "SVM Group2_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Rec.FilterGroup(2); Rec.SetRange(Amount, 2); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C),NoSuch=FILTER(X),Amount=FILTER(>0))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec) + Format(Rec.FilterGroup());
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(A|B|C),Amount=FILTER(>0))|Code: A|B|C, Amount: >0|1B2');
    end;
}

codeunit 50134 "SVM OtherGroupKept_Raise"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Rec.FilterGroup(2); Rec.SetRange(Amount, 1, 4); Rec.FilterGroup(0); Commit(); asserterror begin Rec.SetView('where()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\where()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50135 "SVM KeyMarksDirection_Raise"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Rec.FindFirst(); Rec.Mark(true); Rec.SetCurrentKey("Customer No."); Rec.Ascending(false); Commit(); asserterror begin Rec.SetView('where()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec) + Format(Rec.MarkedOnly()) + Format(Rec.Ascending());
        H.Is(R, 'DB:OkInvalid expression of type: table view.\where()~VERSION(1) SORTING(Customer No.) ORDER(Descending) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1BNoNo');
    end;
}

codeunit 50136 "SVM RowHeld_NextAfterRaise"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Rec.SetRange("Customer No."); Rec.Get('B'); Commit(); asserterror begin Rec.SetView('where()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + Rec.Code + Format(Rec.Next()) + Rec.Code + Rec.GetView();
        H.Is(R, 'DB:OkInvalid expression of type: table view.\where()~B1CVERSION(1) SORTING(Code)');
    end;
}

codeunit 50137 "SVM RowHeld_FindAfterRaise"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ok: Boolean;
    begin
        H.Seed(Rec); Rec.SetRange("Customer No."); Rec.Get('B'); Commit(); asserterror begin Rec.SetView('where()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.TryFind(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\where()~YesB');
    end;
}

codeunit 50138 "SVM PageAction"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; P: TestPage "SVM Page";
    begin
        H.Seed(Rec); H.Keep('where()'); Commit(); P.OpenView(); asserterror begin P.Go.Invoke(); Error('OK~'); end; R := GetLastErrorText();
        H.Is(R, 'Invalid expression of type: table view.\where()');
    end;
}

codeunit 50139 "SVM EmptyCode_CopyFilters"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Q: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Customer No.=FILTER())'); Q.CopyFilters(Rec); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + Q.GetFilters() + '|' + Q.GetFilter("Customer No.") + Format(Q.HasFilter()) + H.Obs(Q);
        H.Is(R, 'DialogOK~~Customer No.: ==|==YesVERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(==))|Customer No.: ==|4A');
    end;
}

codeunit 50140 "SVM Prefix_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Customer=FILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1))|Customer No.: C1|3A');
    end;
}

codeunit 50141 "SVM Prefix_ShorterStart_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Cust=FILTER(1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(1))|Customer No.: 1|0');
    end;
}

codeunit 50142 "SVM Prefix_OfCaption_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Are=FILTER(1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Area=FILTER(1))|Area: 1|0');
    end;
}

codeunit 50143 "SVM Prefix_Timestamp_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(timestamp=FILTER(1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(timestamp=FILTER(1))|timestamp: 1|0');
    end;
}

codeunit 50144 "SVM EmptyName_Quoted_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(=FILTER(''C1''))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(=FILTER(''C1''))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50145 "SVM NoKeyword_ExtensionField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Ext Value=C1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Ext Value=C1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50146 "SVM NoKeyword_FlowField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Qty=C1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Qty=C1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50147 "SVM NoKeyword_One"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Customer No.=1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Customer No.=1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50148 "SVM Blank_BeforeParenthesis"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE ()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE ()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50149 "SVM EmptyWhere_TwoSortFields"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('SORTING(Customer No.,Code) WHERE()'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\SORTING(Customer No.,Code) WHERE()~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50150 "SVM Pair_PrefixName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Cust=FILTER(1),Customer No.=FILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1))|Customer No.: C1|3A');
    end;
}

codeunit 50151 "SVM Number_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(1=FILTER(1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Code=FILTER(1))|Code: 1|0');
    end;
}

codeunit 50152 "SVM DollarSystemId_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE($systemId=FILTER())'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(System ID=FILTER(==))|System ID: ==|4A');
    end;
}

codeunit 50153 "SVM NFilter_Record"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Customer No.=NFILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Customer No.=NFILTER(C1))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50154 "SVM Pair_HyphenName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(NoSuch-X=FILTER(1),Customer No.=FILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1))|Customer No.: C1|3A');
    end;
}

codeunit 50155 "SVM NoKeyword_One_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Customer No.=1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Customer No.=1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50156 "SVM Same_TwoWithOneBad"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C),Customer No.=C1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Code=FILTER(A|B|C),Customer No.=C1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50157 "SVM Same_Dot"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C).Customer No.=FILTER(C1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Code=FILTER(A|B|C).Customer No.=FILTER(C1))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50158 "SVM PairPlainName_Ref"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('WHERE(Customer No.=FILTER(C1),NoSuch=FILTER(1))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DialogOK~~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C1))|Customer No.: C1|3A');
    end;
}

codeunit 50159 "SVM Same_FPB_Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        B: FilterPageBuilder; Ok: Boolean;
    begin
        B.AddTable('R', Database::"SVM Row"); asserterror begin Ok := B.SetView('R', 'WHERE()'); Error('OK~' + Format(Ok)); end; R := GetLastErrorText() + B.GetView('R');
        H.Is(R, 'view condition ``');
    end;
}

codeunit 50160 "SVM Same_FPB_Pair"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        B: FilterPageBuilder; Ok: Boolean;
    begin
        B.AddTable('R', Database::"SVM Row"); asserterror begin Ok := B.SetView('R', 'WHERE(Customer No.=FILTER(C1),Field99=FILTER(X))'); Error('OK~' + Format(Ok)); end; R := GetLastErrorText() + B.GetView('R');
        H.Is(R, 'view field `Field99`');
    end;
}

codeunit 50161 "SVM Same_FPB_EmptyName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        B: FilterPageBuilder; Ok: Boolean;
    begin
        B.AddTable('R', Database::"SVM Row"); asserterror begin Ok := B.SetView('R', 'WHERE(=FILTER(X))'); Error('OK~' + Format(Ok)); end; R := GetLastErrorText() + B.GetView('R');
        H.Is(R, 'OK~YesVERSION(1) SORTING(Code)');
    end;
}

codeunit 50162 "SVM Same_SetAsideTry"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; P: TestPage "SVM Page"; Ok: Boolean;
    begin
        H.Seed(Rec); H.Keep('WHERE()'); Commit(); P.OpenView(); Ok := H.TryGo(P); R := Format(Ok) + H.Err(Ok);
        H.Is(R, 'view condition ``');
    end;
}

codeunit 50163 "SVM Same_Garbage"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row"; Ref: RecordRef;
    begin
        H.Seed(Rec); Ref.Open(Database::"SVM Row"); Ref.Field(2).SetRange('C2'); Commit(); asserterror begin Ref.SetView('garbage'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.ObsRef(Ref);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\garbage~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50164 "SVM Same_Unclosed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Customer No.=FILTER(C1)'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Customer No.=FILTER(C1)~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50165 "SVM Same_InvalidValueBesideBad"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        R: Text;
        Rec: Record "SVM Row";
    begin
        H.Seed(Rec); Commit(); asserterror begin Rec.SetView('WHERE(Code=FILTER(A|B|C),Customer No.=C1,Amount=FILTER(abc))'); Error('OK~'); end; R := GetLastErrorCode() + GetLastErrorText() + '~' + H.Obs(Rec);
        H.Is(R, 'DB:OkInvalid expression of type: table view.\WHERE(Code=FILTER(A|B|C),Customer No.=C1,Amount=FILTER(abc))~VERSION(1) SORTING(Code) WHERE(Customer No.=FILTER(C2))|Customer No.: C2|1B');
    end;
}

codeunit 50166 "SVM German_CaughtOnly"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        Rec: Record "SVM Row";
        Before: Integer;
    begin
        H.Seed(Rec);
        Commit();
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        asserterror Rec.SetView('WHERE()');
        GlobalLanguage(Before);
        H.Is(GetLastErrorCode(), 'DB:Ok');
    end;
}

codeunit 50167 "SVM German_Raise"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        H: Codeunit "SVM Helper";
        Rec: Record "SVM Row";
        Before: Integer;
    begin
        H.Seed(Rec);
        Commit();
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        asserterror Rec.SetView('WHERE()');
        GlobalLanguage(Before);
        H.Is(GetLastErrorCode() + GetLastErrorText(), 'DB:OkUngültiger Ausdruck folgenden Typs: table view.\WHERE()');
    end;
}
