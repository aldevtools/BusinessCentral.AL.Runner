// One test per codeunit: after a refused test the runner marks the later tests of the same codeunit, and the
// table of neighbor-diff then shows that mark instead of the test's own result.
codeunit 50401 "LT RLE T001"
{
    Subtype = Test;

    [Test]
    procedure NoMember_Language_2067()
    var
        Cases: Codeunit "LT RLN No Member";
    begin
        Cases.NoMember_Language_2067();
    end;
}

codeunit 50402 "LT RLE T002"
{
    Subtype = Test;

    [Test]
    procedure NoMember_SessionOnly_1033()
    var
        Cases: Codeunit "LT RLN No Member";
    begin
        Cases.NoMember_SessionOnly_1033();
    end;
}

codeunit 50403 "LT RLE T003"
{
    Subtype = Test;

    [Test]
    procedure ColumnSources_SessionOnly_1033()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.ColumnSources_SessionOnly_1033();
    end;
}

codeunit 50404 "LT RLE T004"
{
    Subtype = Test;

    [Test]
    procedure ColumnSources_Language_2067()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.ColumnSources_Language_2067();
    end;
}

codeunit 50405 "LT RLE T005"
{
    Subtype = Test;

    [Test]
    procedure ColumnSources_Language_1031()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.ColumnSources_Language_1031();
    end;
}

codeunit 50406 "LT RLE T006"
{
    Subtype = Test;

    [Test]
    procedure ColumnSources_Language_1036()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.ColumnSources_Language_1036();
    end;
}

codeunit 50407 "LT RLE T007"
{
    Subtype = Test;

    [Test]
    procedure ColumnSources_Language_1031_Region_deDE()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.ColumnSources_Language_1031_Region_deDE();
    end;
}

codeunit 50408 "LT RLE T008"
{
    Subtype = Test;

    [Test]
    procedure ColumnSources_Region_deDE_Only()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.ColumnSources_Region_deDE_Only();
    end;
}

codeunit 50409 "LT RLE T009"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_SecondSaveAs_SameVariable()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_SecondSaveAs_SameVariable();
    end;
}

codeunit 50410 "LT RLE T010"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_SecondSaveAs_InitSetsNoneThen()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_SecondSaveAs_InitSetsNoneThen();
    end;
}

codeunit 50411 "LT RLE T011"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_ReportVariableLanguage()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_ReportVariableLanguage();
    end;
}

codeunit 50412 "LT RLE T012"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_ReadThroughTheVariable()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_ReadThroughTheVariable();
    end;
}

codeunit 50413 "LT RLE T013"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_StaticRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_StaticRun();
    end;
}

codeunit 50414 "LT RLE T014"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_VariableRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_VariableRun();
    end;
}

codeunit 50415 "LT RLE T015"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_VariableRunModal()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_VariableRunModal();
    end;
}

codeunit 50416 "LT RLE T016"
{
    Subtype = Test;

    [Test]
    procedure InitLanguage_ReportAround_NoLanguage()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InitLanguage_ReportAround_NoLanguage();
    end;
}

codeunit 50417 "LT RLE T017"
{
    Subtype = Test;

    [Test]
    procedure InnerReport_ReportAroundInAnotherLanguage()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.InnerReport_ReportAroundInAnotherLanguage();
    end;
}

codeunit 50418 "LT RLE T018"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadTwice()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadTwice();
    end;
}

codeunit 50419 "LT RLE T019"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterClear()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterClear();
    end;
}

codeunit 50420 "LT RLE T020"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterRun_InitSets()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterRun_InitSets();
    end;
}

codeunit 50421 "LT RLE T021"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterRun_NoneSet()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterRun_NoneSet();
    end;
}

codeunit 50422 "LT RLE T022"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterRun_InitSetsNoneThen()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterRun_InitSetsNoneThen();
    end;
}

codeunit 50423 "LT RLE T023"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SetThenRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SetThenRun();
    end;
}

codeunit 50424 "LT RLE T024"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SetAfterRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SetAfterRun();
    end;
}

codeunit 50425 "LT RLE T025"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_Quit_ReadThenSaveAs()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_Quit_ReadThenSaveAs();
    end;
}

codeunit 50426 "LT RLE T026"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_Quit_SetThenSaveAs()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_Quit_SetThenSaveAs();
    end;
}

codeunit 50427 "LT RLE T027"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_Quit_ReadThenRunTwice()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_Quit_ReadThenRunTwice();
    end;
}

codeunit 50428 "LT RLE T028"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_Quit_SetThenRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_Quit_SetThenRun();
    end;
}

codeunit 50429 "LT RLE T029"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_InitFails_RunsAgain()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_InitFails_RunsAgain();
    end;
}

codeunit 50430 "LT RLE T030"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterSaveAs_NoneSet()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterSaveAs_NoneSet();
    end;
}

codeunit 50431 "LT RLE T031"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterSaveAs_InitSets()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterSaveAs_InitSets();
    end;
}

codeunit 50432 "LT RLE T032"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadAfterSaveAs_LanguageAndRegion()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadAfterSaveAs_LanguageAndRegion();
    end;
}

codeunit 50433 "LT RLE T033"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadRegion()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadRegion();
    end;
}

codeunit 50434 "LT RLE T034"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadRegion_InitSetsRegion()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadRegion_InitSetsRegion();
    end;
}

codeunit 50435 "LT RLE T035"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SetRegion()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SetRegion();
    end;
}

codeunit 50436 "LT RLE T036"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_ReadRegionAfterRun_InitSets()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_ReadRegionAfterRun_InitSets();
    end;
}

codeunit 50437 "LT RLE T037"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SetRegionThenRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SetRegionThenRun();
    end;
}

codeunit 50438 "LT RLE T038"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SetRegionAfterRun()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SetRegionAfterRun();
    end;
}

codeunit 50439 "LT RLE T039"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_NoInitReport()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_NoInitReport();
    end;
}

codeunit 50440 "LT RLE T040"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SessionLanguage1031()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SessionLanguage1031();
    end;
}

codeunit 50441 "LT RLE T041"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_SetZero()
    var
        Cases: Codeunit "LT RLF Tests";
    begin
        Cases.FirstUse_SetZero();
    end;
}

codeunit 50442 "LT RLE T042"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_1033()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_1033();
    end;
}

codeunit 50443 "LT RLE T043"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_1031()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_1031();
    end;
}

codeunit 50444 "LT RLE T044"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_2067()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_2067();
    end;
}

codeunit 50445 "LT RLE T045"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_1036()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_1036();
    end;
}

codeunit 50446 "LT RLE T046"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_1043()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_1043();
    end;
}

codeunit 50447 "LT RLE T047"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_1030()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_1030();
    end;
}

codeunit 50448 "LT RLE T048"
{
    Subtype = Test;

    [Test]
    procedure CaptionML_Session_1034()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.CaptionML_Session_1034();
    end;
}

codeunit 50449 "LT RLE T049"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_1033()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_1033();
    end;
}

codeunit 50450 "LT RLE T050"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_1031()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_1031();
    end;
}

codeunit 50451 "LT RLE T051"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_2067()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_2067();
    end;
}

codeunit 50452 "LT RLE T052"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_1036()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_1036();
    end;
}

codeunit 50453 "LT RLE T053"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_1043()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_1043();
    end;
}

codeunit 50454 "LT RLE T054"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_1030()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_1030();
    end;
}

codeunit 50455 "LT RLE T055"
{
    Subtype = Test;

    [Test]
    procedure TableCaptionML_Session_1034()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TableCaptionML_Session_1034();
    end;
}

codeunit 50456 "LT RLE T056"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_1033()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_1033();
    end;
}

codeunit 50457 "LT RLE T057"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_1031()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_1031();
    end;
}

codeunit 50458 "LT RLE T058"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_2067()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_2067();
    end;
}

codeunit 50459 "LT RLE T059"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_1036()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_1036();
    end;
}

codeunit 50460 "LT RLE T060"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_1043()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_1043();
    end;
}

codeunit 50461 "LT RLE T061"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_1030()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_1030();
    end;
}

codeunit 50462 "LT RLE T062"
{
    Subtype = Test;

    [Test]
    procedure TestFieldCaptionML_Session_1034()
    var
        Cases: Codeunit "LT RLF Caption Tests";
    begin
        Cases.TestFieldCaptionML_Session_1034();
    end;
}

codeunit 50463 "LT RLE T063"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_NoLanguage_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_NoLanguage_CaptionsENU();
    end;
}

codeunit 50464 "LT RLE T064"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnInitReport_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnInitReport_2067_CaptionsNLB();
    end;
}

codeunit 50465 "LT RLE T065"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnInitReport_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnInitReport_1031_CaptionsDEU();
    end;
}

codeunit 50466 "LT RLE T066"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnInitReport_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnInitReport_1036_CaptionsENU();
    end;
}

codeunit 50467 "LT RLE T067"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnInitReport_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnInitReport_1043_CaptionsENU();
    end;
}

codeunit 50468 "LT RLE T068"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnPreReport_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnPreReport_2067_CaptionsNLB();
    end;
}

codeunit 50469 "LT RLE T069"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnPreReport_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnPreReport_1031_CaptionsDEU();
    end;
}

codeunit 50470 "LT RLE T070"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnPreReport_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnPreReport_1036_CaptionsENU();
    end;
}

codeunit 50471 "LT RLE T071"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnPreReport_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnPreReport_1043_CaptionsENU();
    end;
}

codeunit 50472 "LT RLE T072"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnAfterGetRecord_2067_CaptionsNLB();
    end;
}

codeunit 50473 "LT RLE T073"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnAfterGetRecord_1031_CaptionsDEU();
    end;
}

codeunit 50474 "LT RLE T074"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnAfterGetRecord_1036_CaptionsENU();
    end;
}

codeunit 50475 "LT RLE T075"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnAfterGetRecord_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnAfterGetRecord_1043_CaptionsENU();
    end;
}

codeunit 50476 "LT RLE T076"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_FirstRowOnly_2067_CaptionsNLBThenENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_FirstRowOnly_2067_CaptionsNLBThenENU();
    end;
}

codeunit 50477 "LT RLE T077"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_FirstRowOnly_1031_CaptionsDEUThenENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_FirstRowOnly_1031_CaptionsDEUThenENU();
    end;
}

codeunit 50478 "LT RLE T078"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_FirstRowOnly_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_FirstRowOnly_1036_CaptionsENU();
    end;
}

codeunit 50479 "LT RLE T079"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_FirstRowOnly_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_FirstRowOnly_1043_CaptionsENU();
    end;
}

codeunit 50480 "LT RLE T080"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ReportVariable_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ReportVariable_2067_CaptionsNLB();
    end;
}

codeunit 50481 "LT RLE T081"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ReportVariable_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ReportVariable_1031_CaptionsDEU();
    end;
}

codeunit 50482 "LT RLE T082"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ReportVariable_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ReportVariable_1036_CaptionsENU();
    end;
}

codeunit 50483 "LT RLE T083"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ReportVariable_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ReportVariable_1043_CaptionsENU();
    end;
}

codeunit 50484 "LT RLE T084"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_GlobalLanguageInReport_2067_CaptionsNLB();
    end;
}

codeunit 50485 "LT RLE T085"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_GlobalLanguageInReport_1031_CaptionsDEU();
    end;
}

codeunit 50486 "LT RLE T086"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_GlobalLanguageInReport_1036_CaptionsENU();
    end;
}

codeunit 50487 "LT RLE T087"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_GlobalLanguageInReport_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_GlobalLanguageInReport_1043_CaptionsENU();
    end;
}

codeunit 50488 "LT RLE T088"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionOnly_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionOnly_2067_CaptionsNLB();
    end;
}

codeunit 50489 "LT RLE T089"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionOnly_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionOnly_1031_CaptionsDEU();
    end;
}

codeunit 50490 "LT RLE T090"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionOnly_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionOnly_1036_CaptionsENU();
    end;
}

codeunit 50491 "LT RLE T091"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionOnly_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionOnly_1043_CaptionsENU();
    end;
}

codeunit 50492 "LT RLE T092"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionButReport1033_2067_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionButReport1033_2067_CaptionsENU();
    end;
}

codeunit 50493 "LT RLE T093"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionButReport1033_1031_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionButReport1033_1031_CaptionsENU();
    end;
}

codeunit 50494 "LT RLE T094"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionButReport1033_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionButReport1033_1036_CaptionsENU();
    end;
}

codeunit 50495 "LT RLE T095"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_SessionButReport1033_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_SessionButReport1033_1043_CaptionsENU();
    end;
}

codeunit 50496 "LT RLE T096"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnPreReport_2067_StaticSaveAs_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnPreReport_2067_StaticSaveAs_CaptionsNLB();
    end;
}

codeunit 50497 "LT RLE T097"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_OnPreReport_1031_StaticSaveAs_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_OnPreReport_1031_StaticSaveAs_CaptionsDEU();
    end;
}

codeunit 50498 "LT RLE T098"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_2067_CaptionsNLB()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ChildDataItemOwnField_2067_CaptionsNLB();
    end;
}

codeunit 50499 "LT RLE T099"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_1031_CaptionsDEU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ChildDataItemOwnField_1031_CaptionsDEU();
    end;
}

codeunit 50500 "LT RLE T100"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_1036_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ChildDataItemOwnField_1036_CaptionsENU();
    end;
}

codeunit 50501 "LT RLE T101"
{
    Subtype = Test;

    [Test]
    procedure EnumColumn_ChildDataItemOwnField_1043_CaptionsENU()
    var
        Cases: Codeunit "LT RLE Tests";
    begin
        Cases.EnumColumn_ChildDataItemOwnField_1043_CaptionsENU();
    end;
}
