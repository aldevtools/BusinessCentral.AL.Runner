// A cell is `number=log[error]`: `[]` means BC ran the platform method, `own;` the page's own procedure. The expected
// strings are the answers of BC (28 series, standalone probe). Cells that open a page are in tests of their own.
codeunit 65317 "OPM2 Own Method Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "OPM2 Log";

    local procedure RunOne(Page_: Integer)
    var
        P15: TestPage "OPM2 F Src";
        P16: TestPage "OPM2 F SrcTemp";
        P17: TestPage "OPM2 F Other";
        P18: TestPage "OPM2 F OtherTemp";
        P19: TestPage "OPM2 X Src";
        P20: TestPage "OPM2 X SrcTemp";
        P21: TestPage "OPM2 X Other";
        P22: TestPage "OPM2 X OtherTemp";
        P23: TestPage "OPM2 PL";
        P24: TestPage "OPM2 EL";
        P25: TestPage "OPM2 EP";
        P26: TestPage "OPM2 EI";
        P27: TestPage "OPM2 ET";
        P28: TestPage "OPM2 BT";
        P29: TestPage "OPM2 BP";
        P30: TestPage "OPM2 BI";
        P31: TestPage "OPM2 VA";
        P32: TestPage "OPM2 VB";
        P33: TestPage "OPM2 VR";
        P34: TestPage "OPM2 VS";
        P35: TestPage "OPM2 VO";
        P36: TestPage "OPM2 WA";
        P37: TestPage "OPM2 WR";
        P38: TestPage "OPM2 WO";
        P39: TestPage "OPM2 WC";
        P40: TestPage "OPM2 IS";
    begin
        case Page_ of
            40: begin P40.OpenView(); P40.Go.Invoke(); end;
            15: begin P15.OpenView(); P15.Go.Invoke(); end;
            16: begin P16.OpenView(); P16.Go.Invoke(); end;
            17: begin P17.OpenView(); P17.Go.Invoke(); end;
            18: begin P18.OpenView(); P18.Go.Invoke(); end;
            19: begin P19.OpenView(); P19.Go.Invoke(); end;
            20: begin P20.OpenView(); P20.Go.Invoke(); end;
            21: begin P21.OpenView(); P21.Go.Invoke(); end;
            22: begin P22.OpenView(); P22.Go.Invoke(); end;
            23: begin P23.OpenView(); P23.Go.Invoke(); end;
            24: begin P24.OpenView(); P24.Go.Invoke(); end;
            25: begin P25.OpenView(); P25.Go.Invoke(); end;
            26: begin P26.OpenView(); P26.Go.Invoke(); end;
            27: begin P27.OpenView(); P27.Go.Invoke(); end;
            28: begin P28.OpenView(); P28.Go.Invoke(); end;
            29: begin P29.OpenView(); P29.Go.Invoke(); end;
            30: begin P30.OpenView(); P30.Go.Invoke(); end;
            31: begin P31.OpenView(); P31.Go.Invoke(); end;
            32: begin P32.OpenView(); P32.Go.Invoke(); end;
            33: begin P33.OpenView(); P33.Go.Invoke(); end;
            34: begin P34.OpenView(); P34.Go.Invoke(); end;
            35: begin P35.OpenView(); P35.Go.Invoke(); end;
            36: begin P36.OpenView(); P36.Go.Invoke(); end;
            37: begin P37.OpenView(); P37.Go.Invoke(); end;
            38: begin P38.OpenView(); P38.Go.Invoke(); end;
            39: begin P39.OpenView(); P39.Go.Invoke(); end;
        end;
    end;

    // `Cells` lists the cell numbers of the page's action, as '|1|2|'.
    local procedure Check(Page_: Integer; Cells: Text; Expected: Text)
    var
        N: Integer;
        L: Text;
        E: Text;
        Got: Text;
    begin
        for N := 1 to 20 do
            if StrPos(Cells, '|' + Format(N) + '|') > 0 then begin
                Log.Take();
                Log.SetWhich(N);
                ClearLastError();
                asserterror
                begin
                    RunOne(Page_);
                    Error('ran');
                end;
                L := Log.Take();
                E := GetLastErrorText();
                if E = 'ran' then
                    E := '';
                Got += StrSubstNo('%1=%2[%3] ', N, L, CopyStr(E, 1, 45));
            end;
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure Filter_PageCode_SourceTable() begin Check(15, '|1|2|', '1=[] 2=[] '); end;
    [Test]
    procedure Filter_PageCode_SourceTable_OtherArgument() begin Check(15, '|3|4|', '3=[The table IDs do not match.] 4=[The table IDs do not match.] '); end;
    [Test]
    procedure Filter_PageCode_SourceTableTemporary() begin Check(16, '|1|2|', '1=[] 2=[] '); end;
    [Test]
    procedure Filter_PageCode_OtherTable() begin Check(17, '|3|4|', '3=[The table IDs do not match.] 4=[The table IDs do not match.] '); end;
    [Test]
    procedure Filter_PageCode_OtherTableTemporary() begin Check(18, '|3|4|', '3=[The table IDs do not match.] 4=[The table IDs do not match.] '); end;
    [Test]
    procedure Filter_Extension_SourceTable() begin Check(19, '|1|2|', '1=[] 2=[] '); end;
    [Test]
    procedure Filter_Extension_SourceTable_OtherArgument() begin Check(19, '|3|4|', '3=[The table IDs do not match.] 4=[The table IDs do not match.] '); end;
    [Test]
    procedure Filter_Extension_SourceTableTemporary() begin Check(20, '|1|2|', '1=[] 2=[] '); end;
    [Test]
    procedure Filter_Extension_OtherTable() begin Check(21, '|3|4|', '3=[The table IDs do not match.] 4=[The table IDs do not match.] '); end;
    [Test]
    procedure Filter_Extension_OtherTableTemporary() begin Check(22, '|3|4|', '3=[The table IDs do not match.] 4=[The table IDs do not match.] '); end;

    [Test]
    procedure PageCode_Local() begin Check(23, Kept(), '1=[] 2=[] 3=[] 4=[] 5=[] 6=own;[] 7=own;[] 8=[] 9=[] 10=[] 15=own;[] 16=own;[] 17=own;[] 18=own;[] '); end;
    [Test]
    procedure PageCode_Local_Runs() begin Check(23, '|11|12|13|14|', '11=[Unhandled UI: Page 65323] 12=[Unhandled UI: Page 65323] 13=[Unhandled UI: ModalPage 65323] 14=[Unhandled UI: ModalPage 65323] '); end;
    [Test]
    procedure ExtensionLocal() begin Check(24, InExtension(), Platform()); end;
    [Test]
    procedure ExtensionLocal_Runs() begin Check(24, RunCells(), Runs(24)); end;
    [Test]
    procedure ExtensionPublic() begin Check(25, InExtension(), Platform()); end;
    [Test]
    procedure ExtensionPublic_Runs() begin Check(25, RunCells(), Runs(25)); end;
    [Test]
    procedure ExtensionInternal() begin Check(26, InExtension(), Platform()); end;
    [Test]
    procedure ExtensionInternal_Runs() begin Check(26, RunCells(), Runs(26)); end;
    [Test]
    procedure ExtensionProtected() begin Check(27, InExtension(), Platform()); end;
    [Test]
    procedure ExtensionProtected_Runs() begin Check(27, RunCells(), Runs(27)); end;
    [Test]
    procedure BasePageProtected() begin Check(28, InExtension(), Platform()); end;
    [Test]
    procedure BasePageProtected_Runs() begin Check(28, RunCells(), Runs(28)); end;
    [Test]
    procedure BasePagePublic() begin Check(29, InExtension(), Platform()); end;
    [Test]
    procedure BasePagePublic_Runs() begin Check(29, RunCells(), Runs(29)); end;
    [Test]
    procedure BasePageInternal() begin Check(30, InExtension(), Platform()); end;
    [Test]
    procedure BasePageInternal_Runs() begin Check(30, RunCells(), Runs(30)); end;

    [Test]
    procedure AttributesA() begin Check(31, '|1|3|8|9|', '1=[] 3=[] 8=[] 9=[] '); end;
    [Test]
    procedure AttributesA_Runs() begin Check(31, '|11|13|', '11=[Unhandled UI: Page 65331] 13=[Unhandled UI: ModalPage 65331] '); end;
    [Test]
    procedure AttributesB() begin Check(32, '|1|3|8|', '1=[] 3=[] 8=[] '); end;
    [Test]
    procedure AttributesB_Runs() begin Check(32, '|11|13|', '11=[Unhandled UI: Page 65332] 13=[Unhandled UI: ModalPage 65332] '); end;
    [Test]
    procedure ReturnA() begin Check(33, '|1|3|6|8|9|', '1=[] 3=[] 6=own;[] 8=[] 9=[] '); end;
    [Test]
    procedure ReturnA_Runs() begin Check(33, '|11|13|', '11=[Unhandled UI: Page 65333] 13=[Unhandled UI: ModalPage 65333] '); end;
    [Test]
    procedure ReturnB() begin Check(34, '|1|3|9|', '1=[] 3=[] 9=[] '); end;
    [Test]
    procedure ReturnB_Runs() begin Check(34, '|13|', '13=[Unhandled UI: ModalPage 65334] '); end;
    [Test]
    procedure TwoProcedures() begin Check(35, '|1|3|5|6|8|9|', '1=[] 3=[] 5=[] 6=own;[] 8=[] 9=[] '); end;
    [Test]
    procedure TwoProcedures_Runs() begin Check(35, '|11|13|', '11=[Unhandled UI: Page 65335] 13=[Unhandled UI: ModalPage 65335] '); end;
    [Test]
    procedure ExtensionAttributes() begin Check(36, '|1|3|6|8|', '1=[] 3=[] 6=[] 8=[] '); end;
    [Test]
    procedure ExtensionAttributes_Runs() begin Check(36, '|11|13|', '11=[Unhandled UI: Page 65336] 13=[Unhandled UI: ModalPage 65336] '); end;
    [Test]
    procedure ExtensionReturn() begin Check(37, '|1|3|6|8|9|', '1=[] 3=[] 6=[] 8=[] 9=[] '); end;
    [Test]
    procedure ExtensionReturn_Runs() begin Check(37, '|11|13|', '11=[Unhandled UI: Page 65337] 13=[Unhandled UI: ModalPage 65337] '); end;
    [Test]
    procedure ExtensionTwoProcedures() begin Check(38, '|1|3|5|6|8|9|', '1=[] 3=[] 5=[] 6=[] 8=[] 9=[] '); end;
    [Test]
    procedure ExtensionTwoProcedures_Runs() begin Check(38, '|11|13|', '11=[Unhandled UI: Page 65338] 13=[Unhandled UI: ModalPage 65338] '); end;
    [Test]
    procedure ExtensionBesideProtectedOfOtherArity() begin Check(39, '|1|', '1=[] '); end;

    [Test]
    procedure PartInternalSaveRecord() begin Check(40, '|1|', '1=[] '); end;

    // Cells behind the first one of a `_Runs` test, one test each.
    [Test]
    procedure PageCode_RunNoParentheses() begin Check(23, '|12|', '12=[Unhandled UI: Page 65323] '); end;
    [Test]
    procedure PageCode_RunModalNoParentheses() begin Check(23, '|14|', '14=[Unhandled UI: ModalPage 65323] '); end;
    [Test]
    procedure Extension_RunNoParentheses() begin Check(24, '|12|', '12=[Unhandled UI: Page 65324] '); end;
    [Test]
    procedure Extension_RunModalNoParentheses() begin Check(24, '|14|', '14=[Unhandled UI: ModalPage 65324] '); end;
    [Test]
    procedure Extension_Activate() begin Check(24, '|18|', '18=[Unhandled UI: Page 65324] '); end;
    [Test]
    procedure BasePageProtected_Activate() begin Check(28, '|18|', '18=[Unhandled UI: Page 65328] '); end;

    local procedure Kept(): Text
    begin
        exit('|1|2|3|4|5|6|7|8|9|10|15|16|17|18|');
    end;

    local procedure InExtension(): Text
    begin
        exit('|1|2|3|4|5|6|7|8|9|10|15|16|17|');
    end;

    local procedure Platform(): Text
    begin
        exit('1=[] 2=[] 3=[] 4=[] 5=[] 6=[] 7=[] 8=[] 9=[] 10=[] 15=[] 16=[] 17=[] ');
    end;

    local procedure RunCells(): Text
    begin
        exit('|11|12|13|14|');
    end;

    local procedure Runs(Page_: Integer): Text
    var
        Id: Integer;
    begin
        // Cell page 24 is object 65324, and so on.
        Id := 65300 + Page_;
        exit(StrSubstNo('11=[Unhandled UI: Page %1] 12=[Unhandled UI: Page %1] 13=[Unhandled UI: ModalPage %1] 14=[Unhandled UI: ModalPage %1] ', Format(Id, 0, 9)));
    end;
}
