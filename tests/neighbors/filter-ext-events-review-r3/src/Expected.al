// What Business Central showed per cell (BC 28.5), by distinct result.

codeunit 88647 "XA HXR Expected"
{
    procedure Get(Cell: Text): Text
    begin
        case Cell of
            'P_NoneB_None', 'P_NoneB_First', 'P_NoneB_Key', 'P_NoneB_Empty',
            'P_NoneB_Modify', 'P_NoneB_Move', 'P_NoneB_Update', 'P_NoneM_None',
            'P_NoneM_First', 'P_NoneM_Key', 'P_NoneM_Empty', 'P_NoneM_Modify',
            'P_NoneM_Move', 'P_NoneM_Update', 'E_NoneB_None', 'E_NoneB_First',
            'E_NoneB_Key', 'E_NoneB_Empty', 'E_NoneB_Modify', 'E_NoneB_Move',
            'E_NoneB_Update', 'E_NoneM_None', 'E_NoneM_First', 'E_NoneM_Key',
            'E_NoneM_Empty', 'E_NoneM_Modify', 'E_NoneM_Move', 'E_NoneM_Update',
            'S_NoneB_None', 'S_NoneB_First', 'S_NoneB_Key', 'S_NoneB_Empty',
            'S_NoneB_Modify', 'S_NoneB_Move', 'S_NoneB_Update', 'S_NoneM_None',
            'S_NoneM_First', 'S_NoneM_Key', 'S_NoneM_Empty', 'S_NoneM_Modify',
            'S_NoneM_Move', 'S_NoneM_Update':
                exit('EX>10:10 20 30* 40 50 60* ');
            'P_NoneB_Show', 'P_NoneM_Show', 'E_NoneB_Show', 'E_NoneM_Show',
            'S_NoneB_Show', 'S_NoneM_Show':
                exit('EXS30>10:10 20 30* 40 50 60* ');
            'P_InsFrontB_None', 'P_InsFrontB_First', 'P_InsFrontB_Key', 'P_InsFrontB_Empty',
            'P_InsFrontB_Modify', 'P_InsFrontB_Move', 'P_InsFrontB_Update', 'P_InsFrontM_None',
            'P_InsFrontM_First', 'P_InsFrontM_Key', 'P_InsFrontM_Empty', 'P_InsFrontM_Modify',
            'P_InsFrontM_Move', 'P_InsFrontM_Update', 'E_InsFrontB_None', 'E_InsFrontB_First',
            'E_InsFrontB_Key', 'E_InsFrontB_Empty', 'E_InsFrontB_Modify', 'E_InsFrontB_Move',
            'E_InsFrontB_Update', 'E_InsFrontM_None', 'E_InsFrontM_First', 'E_InsFrontM_Key',
            'E_InsFrontM_Empty', 'E_InsFrontM_Modify', 'E_InsFrontM_Move', 'E_InsFrontM_Update',
            'S_InsFrontB_None', 'S_InsFrontB_First', 'S_InsFrontB_Key', 'S_InsFrontB_Empty',
            'S_InsFrontB_Modify', 'S_InsFrontB_Move', 'S_InsFrontB_Update', 'S_InsFrontM_None',
            'S_InsFrontM_First', 'S_InsFrontM_Key', 'S_InsFrontM_Empty', 'S_InsFrontM_Modify',
            'S_InsFrontM_Move', 'S_InsFrontM_Update':
                exit('EX>5*:5* 10 20 30* 40 50 60* ');
            'P_InsFrontB_Show', 'P_InsFrontM_Show', 'E_InsFrontB_Show', 'E_InsFrontM_Show',
            'S_InsFrontB_Show', 'S_InsFrontM_Show':
                exit('EXS30>5*:5* 10 20 30* 40 50 60* ');
            'P_InsBeforeB_None', 'P_InsBeforeB_First', 'P_InsBeforeB_Key', 'P_InsBeforeB_Empty',
            'P_InsBeforeB_Modify', 'P_InsBeforeB_Move', 'P_InsBeforeB_Update', 'E_InsBeforeB_None',
            'E_InsBeforeB_First', 'E_InsBeforeB_Key', 'E_InsBeforeB_Empty', 'E_InsBeforeB_Modify',
            'E_InsBeforeB_Move', 'E_InsBeforeB_Update', 'S_InsBeforeB_None', 'S_InsBeforeB_First',
            'S_InsBeforeB_Key', 'S_InsBeforeB_Empty', 'S_InsBeforeB_Modify', 'S_InsBeforeB_Move',
            'S_InsBeforeB_Update':
                exit('EX>10:10 20 25* 30* 40 50 60* ');
            'P_InsBeforeB_Show', 'E_InsBeforeB_Show', 'S_InsBeforeB_Show':
                exit('EXS30>10:10 20 25* 30* 40 50 60* ');
            'P_DelFirstB_None', 'P_DelFirstB_First', 'P_DelFirstB_Key', 'P_DelFirstB_Empty',
            'P_DelFirstB_Modify', 'P_DelFirstB_Move', 'P_DelFirstB_Update', 'E_DelFirstB_None',
            'E_DelFirstB_First', 'E_DelFirstB_Key', 'E_DelFirstB_Empty', 'E_DelFirstB_Modify',
            'E_DelFirstB_Move', 'E_DelFirstB_Update', 'S_DelFirstB_None', 'S_DelFirstB_First',
            'S_DelFirstB_Key', 'S_DelFirstB_Empty', 'S_DelFirstB_Modify', 'S_DelFirstB_Move',
            'S_DelFirstB_Update':
                exit('EX>20:20 30* 40 50 60* ');
            'P_DelFirstB_Show', 'E_DelFirstB_Show', 'S_DelFirstB_Show':
                exit('EXS30>20:20 30* 40 50 60* ');
            'P_DelLastB_None', 'P_DelLastB_First', 'P_DelLastB_Key', 'P_DelLastB_Empty',
            'P_DelLastB_Modify', 'P_DelLastB_Move', 'P_DelLastB_Update', 'E_DelLastB_None',
            'E_DelLastB_First', 'E_DelLastB_Key', 'E_DelLastB_Empty', 'E_DelLastB_Modify',
            'E_DelLastB_Move', 'E_DelLastB_Update', 'S_DelLastB_None', 'S_DelLastB_First',
            'S_DelLastB_Key', 'S_DelLastB_Empty', 'S_DelLastB_Modify', 'S_DelLastB_Move',
            'S_DelLastB_Update':
                exit('EX>10:10 20 30* 40 50 ');
            'P_DelLastB_Show', 'E_DelLastB_Show', 'S_DelLastB_Show':
                exit('EXS30>10:10 20 30* 40 50 ');
            'P_DelOwnS_None', 'P_DelOwnS_First', 'P_DelOwnS_Key', 'P_DelOwnS_Empty',
            'P_DelOwnS_Move', 'P_DelOwnS_Update', 'E_DelOwnS_None', 'E_DelOwnS_First',
            'E_DelOwnS_Key', 'E_DelOwnS_Empty', 'E_DelOwnS_Move', 'E_DelOwnS_Update',
            'S_DelOwnS_None', 'S_DelOwnS_First', 'S_DelOwnS_Key', 'S_DelOwnS_Empty',
            'S_DelOwnS_Move', 'S_DelOwnS_Update':
                exit('EX>10:10 20 40 50 60* ');
            'P_DelOwnS_Show', 'E_DelOwnS_Show', 'S_DelOwnS_Show':
                exit('EXS30>10:10 20 40 50 60* ');
            'P_DelOwnS_Modify', 'E_DelOwnS_Modify', 'S_DelOwnS_Modify':
                exit('!EX>10:10 20 40 50 60* ');
            'P_ReplB_None', 'P_ReplB_First', 'P_ReplB_Empty', 'P_ReplB_Modify',
            'P_ReplB_Move', 'P_ReplB_Update', 'E_ReplB_None', 'E_ReplB_First',
            'E_ReplB_Empty', 'E_ReplB_Modify', 'E_ReplB_Move', 'E_ReplB_Update',
            'S_ReplB_None', 'S_ReplB_First', 'S_ReplB_Empty', 'S_ReplB_Modify',
            'S_ReplB_Move', 'S_ReplB_Update':
                exit('EX>15*:15* 30* 35* 55* ');
            'P_ReplB_Key', 'E_ReplB_Key', 'S_ReplB_Key':
                exit('nEX>15*:15* 30* 35* 55* ');
            'P_ReplB_Show', 'E_ReplB_Show', 'S_ReplB_Show':
                exit('EXS30>15*:15* 30* 35* 55* ');
        end;
    end;
}
