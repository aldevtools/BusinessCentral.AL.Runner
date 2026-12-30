codeunit 80152 "XA HXQ Expected"
{
    // What BC showed per cell. Cells.al holds the notation.
    procedure Get(Cell: Text): Text
    begin
        case Cell of
            'A_Delete_Land', 'E_Delete_Land', 'P_Delete_Land':
                exit('K4>1:12456*|F1>1:12456*');
            'A_Delete_Stay', 'P_Delete_Stay':
                exit('V4>1:12456*|D>1:12456*');
            'A_Error_Land', 'E_Error_Land', 'E_MoveError_Land', 'P_Error_Land', 'P_MoveError_Land':
                exit('K!4>1:123*456*|F!1>1:123*456*');
            'A_Error_Stay', 'E_Error_Stay', 'E_MoveError_Stay', 'P_Error_Stay', 'P_MoveError_Stay':
                exit('V!3*>1:123*456*|D!>1:123*456*');
            'A_FindLast_Land', 'A_GetOther_Land', 'A_Next_Land', 'A_None_Land', 'A_Reset_Land', 'A_Save_Land', 'A_UpdateTrue_Land',
            'E_Commit_Land', 'E_Editable_Land', 'E_FindFirst_Land', 'E_FindLast_Land', 'E_FindSame_Land', 'E_GetBack_Land', 'E_GetOther_Land',
            'E_Mark_Land', 'E_MoveUpdate_Land', 'E_MoveUpdateTrue_Land', 'E_NextBack_Land', 'E_Next_Land', 'E_None_Land', 'E_Prev_Land',
            'E_RangeReset_Land', 'E_Reset_Land', 'E_Save_Land', 'E_SetPosition_Land', 'E_UpdateFalse_Land', 'E_UpdateTrue_Land',
            'O_FindLast_Land', 'P_Commit_Land', 'P_Editable_Land', 'P_FindFirst_Land', 'P_FindLast_Land', 'P_FindSame_Land', 'P_GetBack_Land',
            'P_GetOther_Land', 'P_Mark_Land', 'P_MoveUpdate_Land', 'P_MoveUpdateTrue_Land', 'P_NextBack_Land', 'P_Next_Land', 'P_None_Land',
            'P_Prev_Land', 'P_RangeReset_Land', 'P_Reset_Land', 'P_Save_Land', 'P_SetPosition_Land', 'P_UpdateFalse_Land', 'P_UpdateTrue_Land':
                exit('K4>1:123*456*|F1>1:123*456*');
            'A_FindLast_Stay', 'A_GetOther_Stay', 'A_Next_Stay', 'A_None_Stay', 'A_Reset_Stay', 'A_Save_Stay', 'A_UpdateTrue_Stay',
            'E_Commit_Stay', 'E_Editable_Stay', 'E_FindFirst_Stay', 'E_FindLast_Stay', 'E_FindSame_Stay', 'E_GetBack_Stay', 'E_GetOther_Stay',
            'E_Mark_Stay', 'E_MoveUpdate_Stay', 'E_MoveUpdateTrue_Stay', 'E_NextBack_Stay', 'E_Next_Stay', 'E_None_Stay', 'E_Prev_Stay',
            'E_RangeReset_Stay', 'E_Reset_Stay', 'E_Save_Stay', 'E_SetPosition_Stay', 'E_UpdateFalse_Stay', 'E_UpdateTrue_Stay',
            'O_FindLast_Stay', 'P_Commit_Stay', 'P_Editable_Stay', 'P_FindFirst_Stay', 'P_FindLast_Stay', 'P_FindSame_Stay', 'P_GetBack_Stay',
            'P_GetOther_Stay', 'P_Mark_Stay', 'P_MoveUpdate_Stay', 'P_MoveUpdateTrue_Stay', 'P_NextBack_Stay', 'P_Next_Stay', 'P_None_Stay',
            'P_Prev_Stay', 'P_RangeReset_Stay', 'P_Reset_Stay', 'P_Save_Stay', 'P_SetPosition_Stay', 'P_UpdateFalse_Stay', 'P_UpdateTrue_Stay':
                exit('V3*>1:123*456*|D>1:123*456*');
            'A_InsertLast_Land', 'E_InsertBack_Land', 'E_InsertLast_Land', 'P_InsertBack_Land', 'P_InsertLast_Land':
                exit('K4>1:123*456*7*|F1>1:123*456*7*');
            'A_InsertLast_Stay', 'E_InsertLast_Stay', 'P_InsertLast_Stay':
                exit('V7*>1:123*456*7*|D>1:123*456*7*');
            'A_RangeIn_Land', 'P_Group2_Land', 'P_GroupLeft_Land', 'P_RangeIn_Land':
                exit('K4>2:23*45|F2>2:23*45');
            'A_RangeIn_Stay', 'E_Group2_Stay', 'E_GroupLeft_Stay', 'E_RangeIn_Stay', 'P_Group2_Stay', 'P_GroupLeft_Stay', 'P_RangeIn_Stay':
                exit('V3*>2:23*45|D>2:23*45');
            'E_AssignKey_Land', 'P_AssignKey_Land':
                exit('Kn5*>5*:|Fn5*>5*:');
            'E_AssignKey_Stay', 'P_AssignKey_Stay':
                exit('V5*>5*:|D>5*:');
            'E_Assign_Land', 'E_AssignSave_Land', 'E_AssignUpdate_Land', 'E_Init_Land', 'E_Modify_Land',
            'P_Assign_Land', 'P_AssignSave_Land', 'P_AssignUpdate_Land', 'P_Init_Land', 'P_Modify_Land':
                exit('K4>1:123456*|F1>1:123456*');
            'E_AssignSave_Stay', 'E_Assign_Stay', 'E_AssignUpdate_Stay', 'E_Init_Stay', 'E_Modify_Stay',
            'P_AssignSave_Stay', 'P_Assign_Stay', 'P_AssignUpdate_Stay', 'P_Init_Stay', 'P_Modify_Stay':
                exit('V3>1:123456*|D>1:123456*');
            'E_ClearRec_Land':
                exit('K4>0:012456*|F1>0:012456*');
            'E_ClearRec_Stay', 'P_ClearRec_Stay':
                exit('V0>0:012456*|D>0:012456*');
            'E_CopyOther_Land', 'P_CopyOther_Land':
                exit('Kn5>5:|Fn5>5:');
            'E_CopyOther_Stay', 'P_CopyOther_Stay':
                exit('V5>5:|D>5:');
            'E_DeleteAll_Land', 'P_DeleteAll_Land':
                exit('Kn>:|Fn>:');
            'E_DeleteAll_Stay', 'P_DeleteAll_Stay':
                exit('V>:|D>:');
            'E_DeleteBack_Land', 'P_DeleteBack_Land':
                exit('K4>1:123*46*|F1>1:123*46*');
            'E_DeleteBack_Stay', 'P_DeleteBack_Stay':
                exit('V3*>1:123*46*|D>1:123*46*');
            'E_Delete_Stay':
                exit('V3*>1:12456*|D>1:12456*');
            'E_Descending_Land', 'E_SetView_Land':
                exit('K4>6*:6*543*21|F1>6*:6*543*21');
            'E_Descending_Stay', 'E_SetView_Stay', 'P_Descending_Stay', 'P_SetView_Stay':
                exit('V3*>6*:6*543*21|D>6*:6*543*21');
            'E_Group2_Land', 'E_GroupLeft_Land', 'E_RangeIn_Land':
                exit('K4>2:23*45|F1>2:23*45');
            'E_InsertBack_Stay', 'P_InsertBack_Stay':
                exit('V3*>1:123*456*7*|D>1:123*456*7*');
            'E_InsertFront_Land':
                exit('K4>0*:0*123*456*|F1>0*:0*123*456*');
            'E_InsertFront_Stay', 'P_InsertFront_Stay':
                exit('V0*>0*:0*123*456*|D>0*:0*123*456*');
            'E_Key_Land', 'P_Key_Land':
                exit('K4>1:14253*6*|F1>1:14253*6*');
            'E_Key_Stay', 'P_Key_Stay':
                exit('V3*>1:14253*6*|D>1:14253*6*');
            'E_MarkedOnly_Land', 'E_RecFilter_Land', 'E_SelectionFilter_Land':
                exit('K4>3*:3*|F1>3*:3*');
            'E_MarkedOnly_Stay', 'E_RecFilter_Stay', 'E_SelectionFilter_Stay',
            'P_MarkedOnly_Stay', 'P_RecFilter_Stay', 'P_SelectionFilter_Stay':
                exit('V3*>3*:3*|D>3*:3*');
            'E_ModifyAll_Land', 'P_ModifyAll_Land':
                exit('K4*>1*:1*2*3*4*5*6*|F1*>1*:1*2*3*4*5*6*');
            'E_ModifyAll_Stay', 'P_ModifyAll_Stay':
                exit('V3*>1*:1*2*3*4*5*6*|D>1*:1*2*3*4*5*6*');
            'E_ModifyBack_Land', 'P_ModifyBack_Land':
                exit('K4>1:123*45*6*|F1>1:123*45*6*');
            'E_ModifyBack_Stay', 'P_ModifyBack_Stay':
                exit('V3*>1:123*45*6*|D>1:123*45*6*');
            'E_RangeDoc_Land':
                exit('K4>23*:3*6*|F1>23*:3*6*');
            'E_RangeDoc_Stay', 'P_RangeDoc_Stay':
                exit('V3*>23*:3*6*|D>23*:3*6*');
            'E_RangeHist_Land':
                exit('K4>13*:3*6*|F1>13*:3*6*');
            'E_RangeHist_Stay', 'P_RangeHist_Stay':
                exit('V3*>13*:3*6*|D>13*:3*6*');
            'E_RangeOut_Land':
                exit('K4>4:456*|F1>4:456*');
            'E_RangeOut_Stay':
                exit('V3*>4:456*|D>4:456*');
            'E_Rename_Land', 'P_Rename_Land':
                exit('Kn7*>7*:|Fn7*>7*:');
            'E_Rename_Stay', 'P_Rename_Stay':
                exit('V7*>7*:|D>7*:');
            'P_ClearRec_Land':
                exit('K4>0:012456*|F0>0:012456*');
            'P_Descending_Land', 'P_SetView_Land':
                exit('K4>6*:6*543*21|F6*>6*:6*543*21');
            'P_InsertFront_Land':
                exit('K4>0*:0*123*456*|F0*>0*:0*123*456*');
            'P_MarkedOnly_Land', 'P_RecFilter_Land', 'P_SelectionFilter_Land':
                exit('Kn3*>3*:3*|F3*>3*:3*');
            'P_RangeDoc_Land':
                exit('Kn3*>23*:3*6*|F3*>23*:3*6*');
            'P_RangeHist_Land':
                exit('Kn3*>13*:3*6*|F3*>13*:3*6*');
            'P_RangeOut_Land':
                exit('K4>4:456*|F4>4:456*');
            'P_RangeOut_Stay':
                exit('V4>4:456*|D>4:456*');
        end;
    end;
}
