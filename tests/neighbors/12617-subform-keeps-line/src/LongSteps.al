// What a load of the long subform of LongParts.al reads upward depends on the steps before it: how many lines the part had
// loaded above its line, and whether a read had shown the end of a view. Each test checks the trace of its last step.
// Expected traces: the cell of the same name, measured on a standalone app for corpus PR 3222.
// A name is the steps, then the lines above and below line 700 of D1, then those of line 701 of D2.
codeunit 80852 "NB SL Long Step Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SL Long Log";

    // Lines loaded above the line the action finds.
    [Test] procedure HX_0_4_200_4() begin Run('HX', 0, 4, 200, 4, 'r701..709 r701..661 r701 r701 c701 =701'); end;
    [Test] procedure HX_1_0_200_4() begin Run('HX', 1, 0, 200, 4, 'r701..709 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure HX_19_0_200_4() begin Run('HX', 19, 0, 200, 4, 'r701..709 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure HX_20_0_200_4() begin Run('HX', 20, 0, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HX_21_0_200_4() begin Run('HX', 21, 0, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HX_150_0_200_4() begin Run('HX', 150, 0, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;

    // The last page finds no line, one page, and the view ends with the first page.
    [Test] procedure HX_37_0_40_0() begin Run('HX', 37, 0, 40, 0, 'r701..661 r701 r661..621 r701 r621 r701 c701 =701'); end;
    [Test] procedure HX_57_0_60_0() begin Run('HX', 57, 0, 60, 0, 'r701..661 r701 r661..621 r701 r621..581 r701 r701 c701 =701'); end;
    [Test] procedure HX_20_0_20_4() begin Run('HX', 20, 0, 20, 4, 'r701..709 r701..661 r701 r701 c701 =701'); end;

    // An earlier short view has shown an end: by the link, and by a move of the host. Without one, each load reads one page.
    [Test] procedure HXS_9_0_200_50() begin Run('HXS', 9, 0, 200, 50, 'r701..739 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure H2S_9_0_200_50() begin Run('H2S', 9, 0, 200, 50, 'r701..739 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HXS_50_50_200_50() begin Run('HXS', 50, 50, 200, 50, 'r701..739 r701..661 r701 r701 c701 =701'); end;
    [Test] procedure H2_50_50_200_0() begin Run('H2', 50, 50, 200, 0, 'r701..661 r701 r701 c701 =701'); end;
    [Test] procedure H2S_50_50_200_0() begin Run('H2S', 50, 50, 200, 0, 'r701..661 r701 r661..621 r701 r621..581 r701 r701 c701 =701'); end;
    [Test] procedure H21S_50_50_200_4() begin Run('H21S', 50, 50, 200, 4, 'r702..740 r702..662 r702 r662..600 r702 r702 c702 =702'); end;
    [Test] procedure HXKS_50_50_200_4() begin Run('HXKS', 50, 50, 200, 4, 'r702..740 r702..662 r702 r662..600 r702 r702 c702 =702'); end;
    [Test] procedure HXKX_50_50_200_50() begin Run('HXKX', 50, 50, 200, 50, 'r703..741 r703..663 r703 r703 c703 =703'); end;

    // An action after an action goes on from the lines counted before the first one, moved with the test's own moves.
    [Test] procedure HXS_20_0_200_50() begin Run('HXS', 20, 0, 200, 50, 'r701..739 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HXNS_19_0_200_14() begin Run('HXNS', 19, 0, 200, 14, 'r703..729 r703..663 r703 r663..583 r703 r703 c703 =703'); end;
    [Test] procedure HXNS_0_4_200_14() begin Run('HXNS', 0, 4, 200, 14, 'r703..729 r703..663 r703 r663..583 r703 r703 c703 =703'); end;
    [Test] procedure HXPS_1_0_200_14() begin Run('HXPS', 1, 0, 200, 14, 'r699..729 r699..659 r699 r699 c699 =699'); end;
    [Test] procedure HXPS_20_0_200_14() begin Run('HXPS', 20, 0, 200, 14, 'r699..729 r699..659 r699 r659..619 r699 r699 c699 =699'); end;
    [Test] procedure HXLS_9_0_200_14() begin Run('HXLS', 9, 0, 200, 14, 'r729..689 r729 r689..649 r729 r649..609 r729 r729 c729 =729'); end;

    // Last, or Last and back to the held line, before the action (cells L_20_0_D5_A50, B_50_50_D5_A50 and B_50_9_D10_A50).
    [Test] procedure LX_20_0_50_4() begin Run('LX', 20, 0, 50, 4, 'r701..709 r701..661 r701 r661..601 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_50_50_50_4() begin Run('HLHX', 50, 50, 50, 4, 'r701..709 r701..661 r701 r661..601 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_50_9_50_9() begin Run('HLHX', 50, 9, 50, 9, 'r701..719 r701..661 r701 r661..601 r701 r701 c701 =701'); end;

    // Last and a move up past the rows held: every line above the line is counted again.
    [Test] procedure HLHX_50_50_200_4() begin Run('HLHX', 50, 50, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_60_50_200_4() begin Run('HLHX', 60, 50, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_61_50_200_4() begin Run('HLHX', 61, 50, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_100_50_200_4() begin Run('HLHX', 100, 50, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;
    [Test] procedure HLHS_100_50_0_0() begin Run('HLHS', 100, 50, 0, 0, 'r700..738 r700..660 r700 r660..580 r700 r700 c700 =700'); end;

    // The same with few lines above the line.
    [Test] procedure HLHX_1_40_200_4() begin Run('HLHX', 1, 40, 200, 4, 'r701..709 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_5_40_200_4() begin Run('HLHX', 5, 40, 200, 4, 'r701..709 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_6_40_200_4() begin Run('HLHX', 6, 40, 200, 4, 'r701..709 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_19_40_200_4() begin Run('HLHX', 19, 40, 200, 4, 'r701..709 r701..661 r701 r661..621 r701 r701 c701 =701'); end;
    [Test] procedure HLHX_20_40_200_4() begin Run('HLHX', 20, 40, 200, 4, 'r701..709 r701..661 r701 r661..581 r701 r701 c701 =701'); end;

    // A second page downward: read with 1 to 5 lines counted above the line, not with 6. HX_1_0_0_20 lands on the first line
    // of the view: BC reads it there too, main and head do not (issue 12904).
    [Test] procedure HX_1_0_0_20() begin Run('HX', 1, 0, 0, 20, 'r701..739 r701 r739..741 r701 r701 c701 =701'); end;
    [Test] procedure HX_2_0_1_24() begin Run('HX', 2, 0, 1, 24, 'r701..739 r701..699 r701 r739..749 r701 r701 c701 =701'); end;
    [Test] procedure HX_4_0_10_60() begin Run('HX', 4, 0, 10, 60, 'r701..739 r701..681 r701 r739..779 r701 r701 c701 =701'); end;
    [Test] procedure HX_3_0_19_40() begin Run('HX', 3, 0, 19, 40, 'r701..739 r701..663 r701 r739..779 r701 r701 c701 =701'); end;
    [Test] procedure HX_5_0_20_24() begin Run('HX', 5, 0, 20, 24, 'r701..739 r701..661 r701 r739..749 r701 r701 c701 =701'); end;
    [Test] procedure HX_2_0_50_60() begin Run('HX', 2, 0, 50, 60, 'r701..739 r701..661 r701 r661..621 r701 r739..779 r701 r701 c701 =701'); end;
    [Test] procedure HX_3_0_50_22() begin Run('HX', 3, 0, 50, 22, 'r701..739 r701..661 r701 r661..621 r701 r739..745 r701 r701 c701 =701'); end;
    [Test] procedure HX_1_0_50_20() begin Run('HX', 1, 0, 50, 20, 'r701..739 r701..661 r701 r661..621 r701 r739..741 r701 r701 c701 =701'); end;
    [Test] procedure HX_1_0_50_40() begin Run('HX', 1, 0, 50, 40, 'r701..739 r701..661 r701 r661..621 r701 r739..779 r701 r701 c701 =701'); end;
    [Test] procedure HX_2_0_50_22() begin Run('HX', 2, 0, 50, 22, 'r701..739 r701..661 r701 r661..621 r701 r739..745 r701 r701 c701 =701'); end;
    [Test] procedure HX_3_0_50_20() begin Run('HX', 3, 0, 50, 20, 'r701..739 r701..661 r701 r661..621 r701 r739..741 r701 r701 c701 =701'); end;
    [Test] procedure HX_3_0_50_21()begin Run('HX', 3, 0, 50, 21, 'r701..739 r701..661 r701 r661..621 r701 r739..743 r701 r701 c701 =701'); end;
    [Test] procedure HX_4_0_50_40() begin Run('HX', 4, 0, 50, 40, 'r701..739 r701..661 r701 r661..621 r701 r739..779 r701 r701 c701 =701'); end;
    [Test] procedure HX_5_0_50_60() begin Run('HX', 5, 0, 50, 60, 'r701..739 r701..661 r701 r661..621 r701 r739..779 r701 r701 c701 =701'); end;
    [Test] procedure HX_6_0_50_40() begin Run('HX', 6, 0, 50, 40, 'r701..739 r701..661 r701 r661..621 r701 r701 c701 =701'); end;

    // Next to the blank line after the action (the part W of the cell HXWV_ with the same numbers). Want '': no row is read.
    [Test] procedure HXWV_17_0_50_4() begin Run('HXNNNNN', 17, 0, 50, 4, 'c0 r621..601 =0'); end;
    [Test] procedure HXWV_18_0_50_4() begin Run('HXNNNNN', 18, 0, 50, 4, ''); end;
    [Test] procedure HXWV_21_0_90_0() begin Run('HXN', 21, 0, 90, 0, 'c0 r581..541 =0'); end;
    [Test] procedure HXWV_22_0_90_0() begin Run('HXN', 22, 0, 90, 0, ''); end;
    [Test] procedure HXNNSWV_9_0_50_4() begin Run('HXNNSNNN', 9, 0, 50, 4, 'c0 r625..601 =0'); end;
    [Test] procedure HXWPWV_9_0_90_4() begin Run('HXNNNNNPN', 9, 0, 90, 4, ''); end;
    // Last has read the page on its way: the 55 moves from the blank line up to 601 need no read.
    [Test] procedure HXLWV_9_0_50_4() begin Run(PadStr('HXLN', 59, 'P'), 9, 0, 50, 4, ''); end;

    // One letter is one step. H: GoToKey(700) of the part; L, N, P: Last, Next, Previous of the part. X, K: an action sets the
    // link to D2, to D1; S: an action that changes nothing. 1, 2: the host goes to D1, to D2.
    local procedure Run(Steps: Text; Above1: Integer; Below1: Integer; Above2: Integer; Below2: Integer; Want: Text)
    var
        Host: TestPage "NB SL Long Card";
        Got: Text;
        i: Integer;
    begin
        MakeLines(Above1, Below1, Above2, Below2);
        Host.OpenEdit();
        for i := 1 to StrLen(Steps) do begin
            Log.Take();
            case Steps[i] of
                'H':
                    Host.Lines.GoToKey(700);
                'L':
                    Host.Lines.Last();
                'N':
                    Host.Lines.Next();
                'P':
                    Host.Lines.Previous();
                'X':
                    Host.ChangeLink.Invoke();
                'K':
                    Host.ChangeLinkBack.Invoke();
                'S':
                    Host.KeepLink.Invoke();
                '1':
                    Host.GoToKey('D1');
                '2':
                    Host.GoToKey('D2');
            end;
        end;
        Got := Log.Take() + '=' + Host.Lines."Line No.".Value();
        if Want = '' then begin
            if Got.Contains('r') then
                Error('want no row read, got %1', Got);
            exit;
        end;
        if Got <> Want then
            Error('want %1, got %2', Want, Got);
    end;

    local procedure MakeLines(Above1: Integer; Below1: Integer; Above2: Integer; Below2: Integer)
    var
        Doc: Record "NB SL Long Doc";
        Line: Record "NB SL Long Line";
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        MakeDoc('D1', 700, Above1, Below1);
        MakeDoc('D2', 701, Above2, Below2);
        Commit();
    end;

    local procedure MakeDoc(DocNo: Code[10]; LineNo: Integer; Above: Integer; Below: Integer)
    var
        Doc: Record "NB SL Long Doc";
        Line: Record "NB SL Long Line";
        i: Integer;
    begin
        Doc."No." := DocNo;
        Doc."Link Code" := DocNo;
        Doc.Insert();
        for i := -Above to Below do begin
            Line."Line No." := LineNo + 2 * i;
            Line."Doc No." := DocNo;
            Line.Insert();
        end;
    end;
}
