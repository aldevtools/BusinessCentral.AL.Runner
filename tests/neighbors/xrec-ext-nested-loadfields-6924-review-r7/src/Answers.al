codeunit 53111 "MRK Answers"
{
    procedure Answer(TestName: Text): Text
    begin
        case TestName of
            'Measured_SameStep_Modify':
                exit('rows OLD2=x OLD3=stored3; log | AfterModify OLD2/step | AfterModify OLD2/x; returned No; error  ; pending ');
            'Measured_DupInsertStep_Modify':
                exit('rows; log | AfterModify OLD2/x; returned No; error  ; pending DB:RecordExists');
            'Measured_SameStep_Delete':
                exit('rows OLD3=stored3; log | AfterModify OLD2/step | AfterDelete OLD2; returned No; error  ; pending ');
            'Mix_OtherStep_BodyWrite_Modify':
                exit('rows OLD2=x OLD3=step; log | AfterModify OLD3/step | AfterModify OLD2/body | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_OtherStep_SubscriberWrite_Modify':
                exit('rows OLD2=x OLD3=step; log | AfterModify OLD2/other | AfterModify OLD3/step | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_OtherStep_ModifyAll_Modify':
                exit('rows OLD2=x OLD3=step; log | AfterModify OLD3/step | AfterModify OLD2/all | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_OtherStep_ModifyFalse_Modify':
                exit('rows OLD2=x OLD3=step; log | AfterModify OLD3/step | AfterModify OLD2/other | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_NewInsertStep_DupInsertFalseSubscriber_Modify':
                exit('rows; log | AfterModify OLD2/x; returned No; error  ; pending DB:RecordExists');
            'Mix_NewInsertStep_ModifyAll_Modify':
                exit('rows NEW=step OLD2=x OLD3=stored3; log | AfterModify OLD2/all | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_SameStep_BodyWrite_Modify':
                exit('rows OLD2=x OLD3=stored3; log | AfterModify OLD2/step | AfterModify OLD2/body | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_SameStep_ModifyFalse_Modify':
                exit('rows OLD2=x OLD3=stored3; log | AfterModify OLD2/step | AfterModify OLD2/other | AfterModify OLD2/x; returned No; error  ; pending ');
            'Mix_OtherStep_BodyWrite_Delete':
                exit('rows OLD3=step; log | AfterModify OLD3/step | AfterModify OLD2/body | AfterDelete OLD2; returned No; error  ; pending ');
            'Try_ModifyTrue_SameStep_Used':
                exit('');
            'Try_ModifyTrue_SameStep_Statement':
                exit('rows OLD2=x OLD3=stored3; log | AfterModify OLD2/step | AfterModify OLD2/x; returned No; error  ; pending ');
            'Try_ModifyTrue_DupInsertStep_Used':
                exit('');
            'Try_ModifyTrue_DupInsertStep_Statement':
                exit('rows; log | AfterModify OLD2/x; returned No; error  ; pending DB:RecordExists');
            'Try_Rename_SameStep_Used':
                exit('');
            'Try_Rename_DupInsertStep_Used':
                exit('');
            'Try_DeleteTrue_SameStep_Used':
                exit('');
        end;
        exit('');
    end;
}
