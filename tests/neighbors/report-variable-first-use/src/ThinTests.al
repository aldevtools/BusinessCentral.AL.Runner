// One test per codeunit: after a refused test the runner marks the later tests of the same codeunit, and the
// table of neighbor-diff then shows that mark instead of the test's own result.
codeunit 50701 "LT RFU T001"
{
    Subtype = Test;

    [Test]
    procedure SetLanguageThenProcedures()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetLanguageThenProcedures();
    end;
}

codeunit 50702 "LT RFU T002"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguageThenProcedureThenRun()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguageThenProcedureThenRun();
    end;
}

codeunit 50703 "LT RFU T003"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguageThenProcedureThenRun_RequestPageOnInit()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguageThenProcedureThenRun_RequestPageOnInit();
    end;
}

codeunit 50704 "LT RFU T004"
{
    Subtype = Test;

    [Test]
    procedure ProcedureThenRun_RequestPageOnInit()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ProcedureThenRun_RequestPageOnInit();
    end;
}

codeunit 50705 "LT RFU T005"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguageThenSetTableViewThenRun()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguageThenSetTableViewThenRun();
    end;
}

codeunit 50706 "LT RFU T006"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguageThenRunRequestPage_Quit()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguageThenRunRequestPage_Quit();
    end;
}

codeunit 50707 "LT RFU T007"
{
    Subtype = Test;

    [Test]
    procedure RunModalThenReadLanguage()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.RunModalThenReadLanguage();
    end;
}

codeunit 50708 "LT RFU T008"
{
    Subtype = Test;

    [Test]
    procedure RunModalThenReadLanguage_PreReportSetsIt()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.RunModalThenReadLanguage_PreReportSetsIt();
    end;
}

codeunit 50709 "LT RFU T009"
{
    Subtype = Test;

    [Test]
    procedure RunThenReadLanguage_PreReportSetsIt()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.RunThenReadLanguage_PreReportSetsIt();
    end;
}

codeunit 50710 "LT RFU T010"
{
    Subtype = Test;

    [Test]
    procedure RunModalThenReadRegion_PreReportSetsIt()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.RunModalThenReadRegion_PreReportSetsIt();
    end;
}

codeunit 50711 "LT RFU T011"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguageThenDefaultLayout()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguageThenDefaultLayout();
    end;
}

codeunit 50712 "LT RFU T012"
{
    Subtype = Test;

    [Test]
    procedure SetLanguage_InitReadsPreview_SaveAs()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetLanguage_InitReadsPreview_SaveAs();
    end;
}

codeunit 50713 "LT RFU T013"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitSetsEnGB()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitSetsEnGB();
    end;
}

codeunit 50714 "LT RFU T014"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitSetsEnGB_VariableSetsDeDE()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitSetsEnGB_VariableSetsDeDE();
    end;
}

codeunit 50715 "LT RFU T015"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitReadsItBack()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitReadsItBack();
    end;
}

codeunit 50716 "LT RFU T016"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitSetsEnUS()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitSetsEnUS();
    end;
}

codeunit 50717 "LT RFU T017"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguage_InitSetsEnUS_ThenRun()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguage_InitSetsEnUS_ThenRun();
    end;
}

codeunit 50718 "LT RFU T018"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitSetsDeDE_ThenSaveAs()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitSetsDeDE_ThenSaveAs();
    end;
}

codeunit 50719 "LT RFU T019"
{
    Subtype = Test;

    [Test]
    procedure SetLanguage_InitSetsDeDE_ThenProcedure()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetLanguage_InitSetsDeDE_ThenProcedure();
    end;
}

codeunit 50720 "LT RFU T020"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguage_InitSetsRegionThenFormats()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguage_InitSetsRegionThenFormats();
    end;
}

codeunit 50721 "LT RFU T021"
{
    Subtype = Test;

    [Test]
    procedure SetLanguage_InitSetsEnGBThenFormats()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetLanguage_InitSetsEnGBThenFormats();
    end;
}

codeunit 50722 "LT RFU T022"
{
    Subtype = Test;

    [Test]
    procedure SetLanguage_InitSetsUnknownRegion()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetLanguage_InitSetsUnknownRegion();
    end;
}

codeunit 50723 "LT RFU T023"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguage_InitSetsNeutralRegion()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguage_InitSetsNeutralRegion();
    end;
}

codeunit 50724 "LT RFU T024"
{
    Subtype = Test;

    [Test]
    procedure SetLanguage_InitSetsLanguageThenUnknownRegion()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetLanguage_InitSetsLanguageThenUnknownRegion();
    end;
}

codeunit 50725 "LT RFU T025"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitSetsLanguageThenEnGB()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitSetsLanguageThenEnGB();
    end;
}

codeunit 50726 "LT RFU T026"
{
    Subtype = Test;

    [Test]
    procedure ReadRegion_InitSetsBlankRegion()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadRegion_InitSetsBlankRegion();
    end;
}

codeunit 50727 "LT RFU T027"
{
    Subtype = Test;

    [Test]
    procedure ReadLanguage_InitSetsLanguageThenDeDEThenFormats()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.ReadLanguage_InitSetsLanguageThenDeDEThenFormats();
    end;
}

codeunit 50728 "LT RFU T028"
{
    Subtype = Test;

    [Test]
    procedure SetRegion_InitSetsLanguageThenFormats()
    var
        Cases: Codeunit "LT RFU Tests";
    begin
        Cases.SetRegion_InitSetsLanguageThenFormats();
    end;
}

codeunit 50729 "LT RFU T029"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L0_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L0_deDE_Words();
    end;
}

codeunit 50730 "LT RFU T030"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L0_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L0_frFR_Words();
    end;
}

codeunit 50731 "LT RFU T031"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L0_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L0_enGB_Words();
    end;
}

codeunit 50732 "LT RFU T032"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L0_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L0_enUS_Words();
    end;
}

codeunit 50733 "LT RFU T033"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1031_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1031_deDE_Words();
    end;
}

codeunit 50734 "LT RFU T034"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1031_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1031_frFR_Words();
    end;
}

codeunit 50735 "LT RFU T035"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1031_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1031_enGB_Words();
    end;
}

codeunit 50736 "LT RFU T036"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1031_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1031_enUS_Words();
    end;
}

codeunit 50737 "LT RFU T037"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1036_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1036_deDE_Words();
    end;
}

codeunit 50738 "LT RFU T038"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1036_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1036_frFR_Words();
    end;
}

codeunit 50739 "LT RFU T039"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1036_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1036_enGB_Words();
    end;
}

codeunit 50740 "LT RFU T040"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1036_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1036_enUS_Words();
    end;
}

codeunit 50741 "LT RFU T041"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L2067_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L2067_deDE_Words();
    end;
}

codeunit 50742 "LT RFU T042"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L2067_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L2067_frFR_Words();
    end;
}

codeunit 50743 "LT RFU T043"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L2067_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L2067_enGB_Words();
    end;
}

codeunit 50744 "LT RFU T044"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L2067_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L2067_enUS_Words();
    end;
}

codeunit 50745 "LT RFU T045"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1031_Names()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1031_Names();
    end;
}

codeunit 50746 "LT RFU T046"
{
    Subtype = Test;

    [Test]
    procedure Run_L1031_Names()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1031_Names();
    end;
}

codeunit 50747 "LT RFU T047"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L1036_Names()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L1036_Names();
    end;
}

codeunit 50748 "LT RFU T048"
{
    Subtype = Test;

    [Test]
    procedure Run_L1036_Names()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1036_Names();
    end;
}

codeunit 50749 "LT RFU T049"
{
    Subtype = Test;

    [Test]
    procedure FirstUse_L2067_Names()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.FirstUse_L2067_Names();
    end;
}

codeunit 50750 "LT RFU T050"
{
    Subtype = Test;

    [Test]
    procedure Run_L2067_Names()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L2067_Names();
    end;
}

codeunit 50751 "LT RFU T051"
{
    Subtype = Test;

    [Test]
    procedure Run_L0_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L0_deDE_Words();
    end;
}

codeunit 50752 "LT RFU T052"
{
    Subtype = Test;

    [Test]
    procedure Run_L0_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L0_frFR_Words();
    end;
}

codeunit 50753 "LT RFU T053"
{
    Subtype = Test;

    [Test]
    procedure Run_L0_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L0_enGB_Words();
    end;
}

codeunit 50754 "LT RFU T054"
{
    Subtype = Test;

    [Test]
    procedure Run_L0_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L0_enUS_Words();
    end;
}

codeunit 50755 "LT RFU T055"
{
    Subtype = Test;

    [Test]
    procedure Run_L1031_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1031_deDE_Words();
    end;
}

codeunit 50756 "LT RFU T056"
{
    Subtype = Test;

    [Test]
    procedure Run_L1031_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1031_frFR_Words();
    end;
}

codeunit 50757 "LT RFU T057"
{
    Subtype = Test;

    [Test]
    procedure Run_L1031_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1031_enGB_Words();
    end;
}

codeunit 50758 "LT RFU T058"
{
    Subtype = Test;

    [Test]
    procedure Run_L1031_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1031_enUS_Words();
    end;
}

codeunit 50759 "LT RFU T059"
{
    Subtype = Test;

    [Test]
    procedure Run_L1036_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1036_deDE_Words();
    end;
}

codeunit 50760 "LT RFU T060"
{
    Subtype = Test;

    [Test]
    procedure Run_L1036_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1036_frFR_Words();
    end;
}

codeunit 50761 "LT RFU T061"
{
    Subtype = Test;

    [Test]
    procedure Run_L1036_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1036_enGB_Words();
    end;
}

codeunit 50762 "LT RFU T062"
{
    Subtype = Test;

    [Test]
    procedure Run_L1036_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L1036_enUS_Words();
    end;
}

codeunit 50763 "LT RFU T063"
{
    Subtype = Test;

    [Test]
    procedure Run_L2067_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L2067_deDE_Words();
    end;
}

codeunit 50764 "LT RFU T064"
{
    Subtype = Test;

    [Test]
    procedure Run_L2067_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L2067_frFR_Words();
    end;
}

codeunit 50765 "LT RFU T065"
{
    Subtype = Test;

    [Test]
    procedure Run_L2067_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L2067_enGB_Words();
    end;
}

codeunit 50766 "LT RFU T066"
{
    Subtype = Test;

    [Test]
    procedure Run_L2067_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.Run_L2067_enUS_Words();
    end;
}

codeunit 50767 "LT RFU T067"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L0_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L0_deDE_Words();
    end;
}

codeunit 50768 "LT RFU T068"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L0_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L0_frFR_Words();
    end;
}

codeunit 50769 "LT RFU T069"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L0_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L0_enGB_Words();
    end;
}

codeunit 50770 "LT RFU T070"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L0_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L0_enUS_Words();
    end;
}

codeunit 50771 "LT RFU T071"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1031_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1031_deDE_Words();
    end;
}

codeunit 50772 "LT RFU T072"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1031_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1031_frFR_Words();
    end;
}

codeunit 50773 "LT RFU T073"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1031_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1031_enGB_Words();
    end;
}

codeunit 50774 "LT RFU T074"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1031_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1031_enUS_Words();
    end;
}

codeunit 50775 "LT RFU T075"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1036_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1036_deDE_Words();
    end;
}

codeunit 50776 "LT RFU T076"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1036_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1036_frFR_Words();
    end;
}

codeunit 50777 "LT RFU T077"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1036_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1036_enGB_Words();
    end;
}

codeunit 50778 "LT RFU T078"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L1036_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L1036_enUS_Words();
    end;
}

codeunit 50779 "LT RFU T079"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L2067_deDE_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L2067_deDE_Words();
    end;
}

codeunit 50780 "LT RFU T080"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L2067_frFR_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L2067_frFR_Words();
    end;
}

codeunit 50781 "LT RFU T081"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L2067_enGB_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L2067_enGB_Words();
    end;
}

codeunit 50782 "LT RFU T082"
{
    Subtype = Test;

    [Test]
    procedure SaveAs_L2067_enUS_Words()
    var
        Cases: Codeunit "LT RRW Tests";
    begin
        Cases.SaveAs_L2067_enUS_Words();
    end;
}
