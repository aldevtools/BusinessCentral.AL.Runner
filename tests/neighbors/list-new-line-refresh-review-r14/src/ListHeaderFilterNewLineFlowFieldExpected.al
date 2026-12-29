// The observed texts of ListHeaderFilterNewLineFlowFieldTests.al, one per test.
codeunit 53068 "NLF Expected"
{
    procedure Cell(Name: Text): Text
    begin
        case Name of
            'N_Nothing': exit('filter=/:|last=/:A_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_Calc': exit('filter=/:|last=/:a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_CalcF': exit('filter=/:|last=/:a_#0,3,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_AsgFlow': exit('filter=/:|last=/:a_#7,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_AsgFilt': exit('filter=/:|last=/:a_#0,0,7;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_CalcNote': exit('filter=/:|last=K001/:a_/x#3,0,0;I_;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'N_NoteCalc': exit('filter=/:|last=K001/:a_/x#3,0,0;I_;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'N_Same': exit('filter=/:|last=/:a_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_CalcUT': exit('filter=/:|last=K001/:a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_CalcUF': exit('filter=/:|last=/:a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_CalcSR': exit('filter=/:|last=/:a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_InsCalc': exit('filter=/:|last=K003/:I_N1;a_N1#4,0,0;|close=|db=4;K001/1/;K002/1/;K003/1/;N1/0/');
            'N_NoteSRCalc': exit('filter=/:|last=/:I_;a_/x#4,0,0;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'N_Calc_In': exit('filter=/:|last=/:a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_Calc_Next': exit('filter=/:|act=/:a_#3,0,0;|last=/:|close=|db=3;K001/1/;K002/1/;K003/1/');
            'N_Calc_Twice': exit('filter=/:|act=/:a_#3,0,0;|last=/:A_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'E_Nothing': exit('filter=/:|last=/:A_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'E_Calc': exit('filter=/:|last=/:a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'E_CalcF': exit('filter=/:|last=/:a_#0,3,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'E_AsgFlow': exit('filter=/:|last=/:a_#7,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'E_AsgFilt': exit('filter=/:|last=/:a_#0,0,7;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'E_CalcNote': exit('filter=/:|last=K001/:a_/x#3,0,0;I_;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'B_Nothing': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;A_;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_Calc': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_CalcF': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#0,3,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_AsgFlow': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#7,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_AsgFilt': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#0,0,7;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_CalcNote': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K001/:R_;a_/x#3,0,0;I_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'B_NoteCalc': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K001/:R_;a_/x#3,0,0;I_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'B_Same': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_CalcUT': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K001/:R_;a_#3,0,0;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_CalcUF': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_CalcSR': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_InsCalc': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K003/:R_;I_N1;a_N1#4,0,0;R_K003;R_K003;R_K002;R_K001;R_K003;R_K003;C_K003;|close=|db=4;K001/1/;K002/1/;K003/1/;N1/0/');
            'B_NoteSRCalc': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;I_;a_/x#4,0,0;R_K001;R_/x;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'B_FindCalc': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K003/:R_;a_K003#3,0,0;R_K003#3,0,0;R_K003;R_K002;R_K001;R_K003;R_K003;C_K003;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_KeyCalc': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K003/:R_;a_N1#3,0,0;I_N1;R_K003;R_K002;R_K001;R_K003;R_K003;C_K003;|close=|db=4;K001/1/;K002/1/;K003/1/;N1/0/');
            'B_KeyCalcUT': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=K003/:R_;I_N1;a_N1#3,0,0;R_K003;R_K003;R_K002;R_K001;R_K003;R_K003;C_K003;|close=|db=4;K001/1/;K002/1/;K003/1/;N1/0/');
            'B_KeyCalcSR': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;I_N1;a_N1#3,0,0;R_K003;R_N1;|close=|db=4;K001/1/;K002/1/;K003/1/;N1/0/');
            'B_Calc_In': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_NoteCalc_In': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/x:R_;a_/x#3,0,0;I_;R_/x;R_K001;R_K002;R_K003;R_/x;R_/x;C_/x;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'B_Calc_Next': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|act=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:|close=|db=3;K001/1/;K002/1/;K003/1/');
            'B_Calc_Twice': exit('filter=/:C_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|act=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|last=/:R_;A_;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_Nothing': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;A_;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_Calc': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_CalcF': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#0,3,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_AsgFlow': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#7,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_AsgFilt': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#0,0,7;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_CalcNote': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=K001/:R_;a_/x#3,0,0;I_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'W_NoteCalc': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=K001/:R_;a_/x#3,0,0;I_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            'W_Same': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_CalcUT': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=K001/:R_;a_#3,0,0;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_CalcUF': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_CalcSR': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#3,0,0;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'W_KeyCalc': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=K003/:R_;a_N1#3,0,0;I_N1;R_K003;R_K002;R_K001;R_K003;R_K003;C_K003;|close=|db=4;K001/1/;K002/1/;K003/1/;N1/0/');
            'W_Calc_In': exit('filter=/:W_;C_;W_;C_;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|last=/:R_;a_#3,0,0;R_K001;R_K001;R_K002;R_K003;R_K001;R_K001;C_K001;W_;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'S_Nothing': exit('filter=//0:C_;C_;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|last=//0:R_#3,0,0;A_#3,0,0;R_K001#3,0,0;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'S_Calc': exit('filter=//0:C_;C_;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|last=//0:R_#3,0,0;a_#3,0,0;R_K001#3,0,0;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'S_AsgFlow': exit('filter=//0:C_;C_;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|last=//0:R_#3,0,0;a_#7,0,0;R_K001#3,0,0;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|close=|db=3;K001/1/;K002/1/;K003/1/');
            'S_CalcNote': exit('filter=//0:C_;C_;R_K001#3,0,0;R_K002#3,0,0;R_K003#3,0,0;R_K001#3,0,0;R_K001#3,0,0;C_K001#3,0,0;C_;|last=K001//4:R_#3,0,0;a_/x#3,0,0;I_;R_K001#4,0,0;R_K002#4,0,0;R_K003#4,0,0;R_K001#4,0,0;R_K001#4,0,0;C_K001#4,0,0;|close=|db=4;/0/x;K001/1/;K002/1/;K003/1/');
            else
                exit('');
        end;
    end;
}
