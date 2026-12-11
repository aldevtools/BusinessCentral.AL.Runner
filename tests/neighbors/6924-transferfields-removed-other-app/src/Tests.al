// TransferFields from a source whose field is declared ObsoleteState = Removed into a live target field of the same
// number. One fact differs per test from the reported shape (al-runner issue 6924: a removed Boolean field of a table of
// the dependency app into a live Boolean field of a table of the dependent app, default arguments).
codeunit 50510 "NXA Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure OneApp_BoolIntoCode5_SkipTrueInitPkFalse()
    var Src: Record "NXA Src Bool"; Tgt: Record "NXA Tgt Code5";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'T3KEEP');
    end;

    [Test]
    procedure BoolIntoInt_Default()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Int";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 5;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S35');
    end;

    [Test]
    procedure BoolIntoCode5_Default()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Code5";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'S3KEEP');
    end;

    [Test]
    procedure LiveSource_IntoRemovedFieldOfOtherApp_Default()
    var Src: Record "NXA Src Live"; Tgt: Record "NXA A Tgt Removed";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Src.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + '', 'S3');
    end;

    [Test]
    procedure RemovedOnBothSides_TwoApps_Default()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Removed";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; 
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + '', 'S3');
    end;

    [Test]
    procedure BoolIntoBool_Default()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure BoolIntoBool_InitPkFalse()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'T3Yes');
    end;

    [Test]
    procedure BoolIntoBool_SkipTrueInitPkTrue()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src, true, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure BoolIntoBool_TemporaryTarget()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool" temporary;
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure BoolIntoBool_TemporarySource()
    var Src: Record "NXA A Src Bool" temporary; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure BoolIntoBool_SourceReadFromDatabase()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3; Src.Insert(); Src.Get('S');
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure ExtensionFieldOfThirdApp_IntoBool_Default()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA Tgt Ext No";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.Flag := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.Flag), 'S3Yes');
    end;

    [Test]
    procedure OneApp_BoolIntoBool_Default()
    var Src: Record "NXA Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure OneApp_BoolIntoCode5_Default()
    var Src: Record "NXA Src Bool"; Tgt: Record "NXA Tgt Code5";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'S3KEEP');
    end;

    [Test]
    procedure OneApp_BoolIntoCode5_InitPkFalse()
    var Src: Record "NXA Src Bool"; Tgt: Record "NXA Tgt Code5";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'T3KEEP');
    end;

    [Test]
    procedure BoolIntoBool_SkipTrueInitPkFalse()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'T3Yes');
    end;

    [Test]
    procedure ExtensionFieldOfTargetApp_IntoBool_Default()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA Tgt Main Ext No";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.MainFlag := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.MainFlag), 'S3Yes');
    end;

    [Test]
    procedure TablesOfOneApp_FieldsOfTwo_Default()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA A Tgt Ext No";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.Flag := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.Flag), 'S3Yes');
    end;

    [Test]
    procedure AppsWithoutDependency_BoolIntoBool_Default()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA C Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure OneApp_BoolIntoBool_SkipTrueInitPkFalse()
    var Src: Record "NXA Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'T3Yes');
    end;

    [Test]
    procedure OneApp_BoolIntoCode10_Default()
    var Src: Record "NXA Src Bool"; Tgt: Record "NXA Tgt Code10";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'S3KEEP');
    end;

    [Test]
    procedure IntIntoInt_Default()
    var Src: Record "NXA A Src Int"; Tgt: Record "NXA Tgt Int";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 5;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S35');
    end;

    [Test]
    procedure CodeIntoCode_Default()
    var Src: Record "NXA A Src Code"; Tgt: Record "NXA Tgt Code20";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'S3KEEP');
    end;

    [Test]
    procedure DecIntoDec_Default()
    var Src: Record "NXA A Src Dec"; Tgt: Record "NXA Tgt Dec";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 5.5;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S35.5');
    end;

    [Test]
    procedure Code10IntoCode10_Default()
    var Src: Record "NXA A Src Code10"; Tgt: Record "NXA Tgt Code10";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'S3KEEP');
    end;

    [Test]
    procedure Text30IntoText30_Default()
    var Src: Record "NXA A Src Text30"; Tgt: Record "NXA Tgt Text30";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 'keep';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F2, 'S3keep');
    end;

    [Test]
    procedure DateIntoDate_Default()
    var Src: Record "NXA A Src Date"; Tgt: Record "NXA Tgt Date";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := DMY2Date(5, 6, 2025);
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2, 0, 9), 'S32025-06-05');
    end;

    [Test]
    procedure DateTimeIntoDateTime_Default()
    var Src: Record "NXA A Src DateTime"; Tgt: Record "NXA Tgt DateTime";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := CreateDateTime(DMY2Date(5, 6, 2025), 120000T);
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2, 0, 9), 'S32025-06-05T12:00:00Z');
    end;

    [Test]
    procedure OptionIntoOption_Default()
    var Src: Record "NXA A Src Option"; Tgt: Record "NXA Tgt Option";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := Tgt.F2::Beta;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Beta');
    end;

    [Test]
    procedure EnumIntoEnum_Default()
    var Src: Record "NXA A Src Enum"; Tgt: Record "NXA Tgt Enum";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := "NXA A Kind"::Beta;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Beta');
    end;

    [Test]
    procedure IntIntoInt_SkipTrueInitPkFalse()
    var Src: Record "NXA A Src Int"; Tgt: Record "NXA Tgt Int";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 5;
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'T35');
    end;

    [Test]
    procedure IntSourceOfDependentApp_IntoLiveOfA_Default()
    var Src: Record "NXA B Src Int"; Tgt: Record "NXA A Tgt Int";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 5;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S35');
    end;

    [Test]
    procedure IntIntoIntOfUnrelatedApp_Default()
    var Src: Record "NXA A Src Int"; Tgt: Record "NXA C Tgt Int";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := 5;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S35');
    end;

    [Test]
    procedure BoolSourceOfDependentApp_IntoLiveOfA_Default()
    var Src: Record "NXA B Src Bool"; Tgt: Record "NXA A Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure BoolIntoBool_TargetReadFromDatabase()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA Tgt Bool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true; Tgt.Insert(); Tgt.Get('T');
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure RemovedSource_IntoPrimaryKeyField()
    var Src: Record "NXA A Src Bool"; Tgt: Record "NXA A Tgt PkBool";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.F2 := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F2), 'S3Yes');
    end;

    [Test]
    procedure TablesOfOneApp_ExtFieldsOfOtherApp_BoolIntoBool()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA A Ext Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt."B Flag" := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt."B Flag"), 'S3Yes');
    end;

    [Test]
    procedure TablesOfOneApp_ExtFieldsOfOtherApp_BoolIntoCode5()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA A Ext Tgt5";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt."B Flag5" := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt."B Flag5", 'S3KEEP');
    end;

    [Test]
    procedure ExtFieldsOfThirdApp_TargetAppDepends_IntIntoInt()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA B Tgt Ext Host";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt."Main Live Int" := 5;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt."Main Live Int"), 'S35');
    end;

    [Test]
    procedure ExtFieldsOfThirdApp_UnrelatedTables_BoolIntoBool()
    var Src: Record "NXA A Ext Src"; Tgt: Record "NXA C Tgt Ext Host";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt."Main Live Flag" := true;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt."Main Live Flag"), 'S3Yes');
    end;
}
