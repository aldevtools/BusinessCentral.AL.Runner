codeunit 50105 "MG Errors Tests"
{
    Subtype = Test;

    var
        Cfg: Codeunit "MG Cfg";
        Out: Text;
        Msgs: Text;
        Assert: Codeunit Assert;
        Want: Text;

    [Test]
    [HandlerFunctions('H2,MH')]
    procedure Errors_H_Msg()
    begin
        Seed();
        Want := 'E=boom code=Dialog msg=[boom] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Error_q_M', 'H', 'Error', 'q');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Empty_q_M', 'H', 'Empty', 'q');
        Want := 'E=Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestField msg=[Name must have a value in MG Row: No.=. It cannot be zero or empty.] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_TestField_q_M', 'H', 'TestField', 'q');
        Want := 'E=You must specify Name in MG Row No.=''''. code=NCLCSRTS:TableErrorStr msg=[You must specify Name in MG Row No.=''''.] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_FieldError_q_M', 'H', 'FieldError', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Get_q_M', 'H', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,past,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Insert_q_M', 'H', 'Insert', 'q');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Confirm_q_M', 'H', 'Confirm', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Modify_q_M', 'H', 'Modify', 'q');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2')]
    procedure Errors_H_NoMsg()
    begin
        Seed();
        Want := 'E=Unhandled UI: Message boom code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Error_q_H', 'H', 'Error', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Error_q_F', 'H', 'Error', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\boom code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Error_c_H', 'H', 'Error', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Error_c_F', 'H', 'Error', 'c');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Empty_q_H', 'H', 'Empty', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Empty_q_F', 'H', 'Empty', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Empty_c_H', 'H', 'Empty', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Empty_c_F', 'H', 'Empty', 'c');
        Want := 'E=Unhandled UI: Message Name must have a value in MG Row: No.=. It cannot be zero or empty. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_TestField_q_H', 'H', 'TestField', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_TestField_q_F', 'H', 'TestField', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_TestField_c_H', 'H', 'TestField', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_TestField_c_F', 'H', 'TestField', 'c');
        Want := 'E=Unhandled UI: Message You must specify Name in MG Row No.=''''. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_FieldError_q_H', 'H', 'FieldError', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_FieldError_q_F', 'H', 'FieldError', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\You must specify Name in MG Row No.=''''. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_FieldError_c_H', 'H', 'FieldError', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_FieldError_c_F', 'H', 'FieldError', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Get_q_H', 'H', 'Get', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Get_q_F', 'H', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Get_c_H', 'H', 'Get', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Get_c_F', 'H', 'Get', 'c');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,past,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Insert_q_H', 'H', 'Insert', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,past,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Insert_q_F', 'H', 'Insert', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,past,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Insert_c_H', 'H', 'Insert', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,past,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Insert_c_F', 'H', 'Insert', 'c');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Confirm_q_H', 'H', 'Confirm', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Confirm_q_F', 'H', 'Confirm', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Confirm_c_H', 'H', 'Confirm', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Confirm_c_F', 'H', 'Confirm', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Modify_q_H', 'H', 'Modify', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Modify_q_F', 'H', 'Modify', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('H_Modify_c_H', 'H', 'Modify', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('H_Modify_c_F', 'H', 'Modify', 'c');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2,MH')]
    procedure Errors_A_Msg()
    begin
        Seed();
        Want := 'E=boom code=Dialog msg=[boom] trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Error_q_M', 'A', 'Error', 'q');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Empty_q_M', 'A', 'Empty', 'q');
        Want := 'E=Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestField msg=[Name must have a value in MG Row: No.=. It cannot be zero or empty.] trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_TestField_q_M', 'A', 'TestField', 'q');
        Want := 'E=You must specify Name in MG Row No.=''''. code=NCLCSRTS:TableErrorStr msg=[You must specify Name in MG Row No.=''''.] trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_FieldError_q_M', 'A', 'FieldError', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Get_q_M', 'A', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,past,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Insert_q_M', 'A', 'Insert', 'q');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Confirm_q_M', 'A', 'Confirm', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Modify_q_M', 'A', 'Modify', 'q');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2')]
    procedure Errors_A_NoMsg()
    begin
        Seed();
        Want := 'E=Unhandled UI: Message boom code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Error_q_H', 'A', 'Error', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Error_q_F', 'A', 'Error', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\boom code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Error_c_H', 'A', 'Error', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Error_c_F', 'A', 'Error', 'c');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Empty_q_H', 'A', 'Empty', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Empty_q_F', 'A', 'Empty', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Empty_c_H', 'A', 'Empty', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Empty_c_F', 'A', 'Empty', 'c');
        Want := 'E=Unhandled UI: Message Name must have a value in MG Row: No.=. It cannot be zero or empty. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_TestField_q_H', 'A', 'TestField', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_TestField_q_F', 'A', 'TestField', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_TestField_c_H', 'A', 'TestField', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_TestField_c_F', 'A', 'TestField', 'c');
        Want := 'E=Unhandled UI: Message You must specify Name in MG Row No.=''''. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_FieldError_q_H', 'A', 'FieldError', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_FieldError_q_F', 'A', 'FieldError', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\You must specify Name in MG Row No.=''''. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_FieldError_c_H', 'A', 'FieldError', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_FieldError_c_F', 'A', 'FieldError', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Get_q_H', 'A', 'Get', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Get_q_F', 'A', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Get_c_H', 'A', 'Get', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Get_c_F', 'A', 'Get', 'c');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,past,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Insert_q_H', 'A', 'Insert', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,past,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Insert_q_F', 'A', 'Insert', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,past,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Insert_c_H', 'A', 'Insert', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,past,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Insert_c_F', 'A', 'Insert', 'c');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Confirm_q_H', 'A', 'Confirm', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Confirm_q_F', 'A', 'Confirm', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Confirm_c_H', 'A', 'Confirm', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Confirm_c_F', 'A', 'Confirm', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Modify_q_H', 'A', 'Modify', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Modify_q_F', 'A', 'Modify', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('A_Modify_c_H', 'A', 'Modify', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('A_Modify_c_F', 'A', 'Modify', 'c');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2,MH')]
    procedure Errors_X_Msg()
    begin
        Seed();
        Want := 'E=boom code=Dialog msg=[boom] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Error_q_M', 'X', 'Error', 'q');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Empty_q_M', 'X', 'Empty', 'q');
        Want := 'E=Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestField msg=[Name must have a value in MG Row: No.=. It cannot be zero or empty.] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_TestField_q_M', 'X', 'TestField', 'q');
        Want := 'E=You must specify Name in MG Row No.=''''. code=NCLCSRTS:TableErrorStr msg=[You must specify Name in MG Row No.=''''.] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_FieldError_q_M', 'X', 'FieldError', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Get_q_M', 'X', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,past,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Insert_q_M', 'X', 'Insert', 'q');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Confirm_q_M', 'X', 'Confirm', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Modify_q_M', 'X', 'Modify', 'q');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2')]
    procedure Errors_X_NoMsg()
    begin
        Seed();
        Want := 'E=Unhandled UI: Message boom code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Error_q_H', 'X', 'Error', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Error_q_F', 'X', 'Error', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\boom code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Error_c_H', 'X', 'Error', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Error_c_F', 'X', 'Error', 'c');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Empty_q_H', 'X', 'Empty', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Empty_q_F', 'X', 'Empty', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Empty_c_H', 'X', 'Empty', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Empty_c_F', 'X', 'Empty', 'c');
        Want := 'E=Unhandled UI: Message Name must have a value in MG Row: No.=. It cannot be zero or empty. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_TestField_q_H', 'X', 'TestField', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_TestField_q_F', 'X', 'TestField', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_TestField_c_H', 'X', 'TestField', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_TestField_c_F', 'X', 'TestField', 'c');
        Want := 'E=Unhandled UI: Message You must specify Name in MG Row No.=''''. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_FieldError_q_H', 'X', 'FieldError', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_FieldError_q_F', 'X', 'FieldError', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\You must specify Name in MG Row No.=''''. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_FieldError_c_H', 'X', 'FieldError', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_FieldError_c_F', 'X', 'FieldError', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Get_q_H', 'X', 'Get', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Get_q_F', 'X', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Get_c_H', 'X', 'Get', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Get_c_F', 'X', 'Get', 'c');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,past,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Insert_q_H', 'X', 'Insert', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,past,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Insert_q_F', 'X', 'Insert', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,past,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Insert_c_H', 'X', 'Insert', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,past,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Insert_c_F', 'X', 'Insert', 'c');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Confirm_q_H', 'X', 'Confirm', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Confirm_q_F', 'X', 'Confirm', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Confirm_c_H', 'X', 'Confirm', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Confirm_c_F', 'X', 'Confirm', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Modify_q_H', 'X', 'Modify', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Modify_q_F', 'X', 'Modify', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('X_Modify_c_H', 'X', 'Modify', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('X_Modify_c_F', 'X', 'Modify', 'c');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2,MH')]
    procedure Errors_SH_Msg()
    begin
        Seed();
        Want := 'E=boom code=Dialog msg=[boom] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Error_q_M', 'SH', 'Error', 'q');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Empty_q_M', 'SH', 'Empty', 'q');
        Want := 'E=Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestField msg=[Name must have a value in MG Row: No.=. It cannot be zero or empty.] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_TestField_q_M', 'SH', 'TestField', 'q');
        Want := 'E=You must specify Name in MG Row No.=''''. code=NCLCSRTS:TableErrorStr msg=[You must specify Name in MG Row No.=''''.] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_FieldError_q_M', 'SH', 'FieldError', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Get_q_M', 'SH', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,past,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Insert_q_M', 'SH', 'Insert', 'q');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Confirm_q_M', 'SH', 'Confirm', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Modify_q_M', 'SH', 'Modify', 'q');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2')]
    procedure Errors_SH_NoMsg()
    begin
        Seed();
        Want := 'E=Unhandled UI: Message boom code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Error_q_H', 'SH', 'Error', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Error_q_F', 'SH', 'Error', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\boom code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Error_c_H', 'SH', 'Error', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Error_c_F', 'SH', 'Error', 'c');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Empty_q_H', 'SH', 'Empty', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Empty_q_F', 'SH', 'Empty', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Empty_c_H', 'SH', 'Empty', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Empty_c_F', 'SH', 'Empty', 'c');
        Want := 'E=Unhandled UI: Message Name must have a value in MG Row: No.=. It cannot be zero or empty. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_TestField_q_H', 'SH', 'TestField', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_TestField_q_F', 'SH', 'TestField', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_TestField_c_H', 'SH', 'TestField', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_TestField_c_F', 'SH', 'TestField', 'c');
        Want := 'E=Unhandled UI: Message You must specify Name in MG Row No.=''''. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_FieldError_q_H', 'SH', 'FieldError', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_FieldError_q_F', 'SH', 'FieldError', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\You must specify Name in MG Row No.=''''. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_FieldError_c_H', 'SH', 'FieldError', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_FieldError_c_F', 'SH', 'FieldError', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Get_q_H', 'SH', 'Get', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Get_q_F', 'SH', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Get_c_H', 'SH', 'Get', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Get_c_F', 'SH', 'Get', 'c');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,past,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Insert_q_H', 'SH', 'Insert', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,past,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Insert_q_F', 'SH', 'Insert', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c,past | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Insert_c_H', 'SH', 'Insert', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c,past | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Insert_c_F', 'SH', 'Insert', 'c');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Confirm_q_H', 'SH', 'Confirm', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Confirm_q_F', 'SH', 'Confirm', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Confirm_c_H', 'SH', 'Confirm', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Confirm_c_F', 'SH', 'Confirm', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Modify_q_H', 'SH', 'Modify', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Modify_q_F', 'SH', 'Modify', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SH_Modify_c_H', 'SH', 'Modify', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SH_Modify_c_F', 'SH', 'Modify', 'c');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2,MH')]
    procedure Errors_SA_Msg()
    begin
        Seed();
        Want := 'E=boom code=Dialog msg=[boom] trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Error_q_M', 'SA', 'Error', 'q');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Empty_q_M', 'SA', 'Empty', 'q');
        Want := 'E=Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestField msg=[Name must have a value in MG Row: No.=. It cannot be zero or empty.] trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_TestField_q_M', 'SA', 'TestField', 'q');
        Want := 'E=You must specify Name in MG Row No.=''''. code=NCLCSRTS:TableErrorStr msg=[You must specify Name in MG Row No.=''''.] trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_FieldError_q_M', 'SA', 'FieldError', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Get_q_M', 'SA', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,past,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Insert_q_M', 'SA', 'Insert', 'q');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Confirm_q_M', 'SA', 'Confirm', 'q');
        Want := 'E=The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=DB:RecordNotFound msg=[The MG Row does not exist. Identification fields and values: No.=''NOPE''] trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Modify_q_M', 'SA', 'Modify', 'q');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [Test]
    [HandlerFunctions('H2')]
    procedure Errors_SA_NoMsg()
    begin
        Seed();
        Want := 'E=Unhandled UI: Message boom code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Error_q_H', 'SA', 'Error', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Error_q_F', 'SA', 'Error', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\boom code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Error_c_H', 'SA', 'Error', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Error_c_F', 'SA', 'Error', 'c');
        Want := 'E= code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Empty_q_H', 'SA', 'Empty', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Empty_q_F', 'SA', 'Empty', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Empty_c_H', 'SA', 'Empty', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Empty_c_F', 'SA', 'Empty', 'c');
        Want := 'E=Unhandled UI: Message Name must have a value in MG Row: No.=. It cannot be zero or empty. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_TestField_q_H', 'SA', 'TestField', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_TestField_q_F', 'SA', 'TestField', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Name must have a value in MG Row: No.=. It cannot be zero or empty. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_TestField_c_H', 'SA', 'TestField', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_TestField_c_F', 'SA', 'TestField', 'c');
        Want := 'E=Unhandled UI: Message You must specify Name in MG Row No.=''''. code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_FieldError_q_H', 'SA', 'FieldError', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_FieldError_q_F', 'SA', 'FieldError', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\You must specify Name in MG Row No.=''''. code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_FieldError_c_H', 'SA', 'FieldError', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_FieldError_c_F', 'SA', 'FieldError', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Get_q_H', 'SA', 'Get', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Get_q_F', 'SA', 'Get', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Get_c_H', 'SA', 'Get', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Get_c_F', 'SA', 'Get', 'c');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,past,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Insert_q_H', 'SA', 'Insert', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,past,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Insert_q_F', 'SA', 'Insert', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The record in table MG Row already exists. Identification fields and values: No.=''1'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,past,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Insert_c_H', 'SA', 'Insert', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,past,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Insert_c_F', 'SA', 'Insert', 'c');
        Want := 'E=Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Confirm_q_H', 'SA', 'Confirm', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Confirm_q_F', 'SA', 'Confirm', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\Unhandled UI: Confirm Sure? code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Confirm_c_H', 'SA', 'Confirm', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Confirm_c_F', 'SA', 'Confirm', 'c');
        Want := 'E=Unhandled UI: Message The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=MissingUIHandler msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Modify_q_H', 'SA', 'Modify', 'q');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Modify_q_F', 'SA', 'Modify', 'q');
        Want := 'E=One or more errors occurred while closing the page.\\The MG Row does not exist. Identification fields and values: No.=''NOPE'' code=TestWrapped msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2H('SA_Modify_c_H', 'SA', 'Modify', 'c');
        Want := 'E=HERR code=Dialog msg= trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c | again E=NOERR trace=H.o,A.o,B.o,B.q,A.q,SA.q,H.q,X.q,SH.q,B.c,A.c,SA.c,H.c,X.c,SH.c';
        R2F('SA_Modify_c_F', 'SA', 'Modify', 'c');
        Assert.AreEqual('', Out, 'rows that differ');
    end;

    [ModalPageHandler]
    procedure H2(var T: TestPage "MG Host")
    begin
        if Cfg.Ok() then
            T.OK().Invoke()
        else
            Error('HERR');
    end;

    [MessageHandler]
    procedure MH(M: Text[1024])
    begin
        Msgs += '[' + M + ']';
    end;

    local procedure R2H(Name: Text; Site: Text; Kind: Text; Phase: Text)
    var
        P: Page "MG Host";
        S: Text;
    begin
        Cfg.Errors(Site, Kind, Phase);
        Msgs := '';
        ClearLastError();
        asserterror P.RunModal();
        S := 'E=' + GetLastErrorText() + ' code=' + GetLastErrorCode() + ' msg=' + Msgs + ' trace=' + Cfg.Trace();
        Cfg.Again();
        ClearLastError();
        asserterror begin
            P.RunModal();
            Error('NOERR');
        end;
        S += ' | again E=' + GetLastErrorText() + ' trace=' + Cfg.Trace();
        Done(Name, S);
    end;

    local procedure R2F(Name: Text; Site: Text; Kind: Text; Phase: Text)
    var
        P: Page "MG Host";
        S: Text;
    begin
        Cfg.Errors(Site, Kind, Phase);
        Msgs := '';
        ClearLastError();
        asserterror Below2(P);
        S := 'E=' + GetLastErrorText() + ' code=' + GetLastErrorCode() + ' msg=' + Msgs + ' trace=' + Cfg.Trace();
        Cfg.Again();
        ClearLastError();
        asserterror begin
            P.RunModal();
            Error('NOERR');
        end;
        S += ' | again E=' + GetLastErrorText() + ' trace=' + Cfg.Trace();
        Done(Name, S);
    end;

    local procedure Below2(var P: Page "MG Host")
    begin
        P.RunModal();
    end;

    local procedure Seed()
    var
        R: Record "MG Row";
    begin
        Out := '';
        R.DeleteAll();
        R."No." := '1';
        R.Insert();
        Commit();
    end;

    local procedure Done(Name: Text; S: Text)
    begin
        if S <> Want then
            Out += Name + ': ' + S + '; ';
    end;
}
