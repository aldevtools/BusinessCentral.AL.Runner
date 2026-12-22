codeunit 52437 "NNL Main Answers"
{
    procedure Answer(TestName: Text): Text
    begin
        case TestName of
            'Keep_Nested_OuterTemporaryModify_InsertTrue':
                exit('');
            'Keep_Nested_OuterFilteredModify_InsertTrue':
                exit('');
            'Keep_Nested_OuterWholeWriteModify_RecByVarInsert':
                exit('');
            'Keep_Nested_OuterModify_RecByVarInsert':
                exit('');
            'Keep_Nested_ModifyFalseSameRow_ModifyTrue':
                exit('rows OLD2=x OLD3=stored3; log; returned ; last error  ');
            'Keep_Nested_ModifyAllSameRow_ModifyTrue':
                exit('rows OLD2=x OLD3=stored3; log; returned ; last error  ');
            'Keep_Nested_ModifyFalseSameRow_DeleteTrue':
                exit('rows OLD3=stored3; log | E.OnDelete R=OLD2/stored2 X=OLD2/stored2 | E.OnDelete after R=OLD2/stored2 X=OLD2/stored2; returned ; last error  ');
            'Keep_Nested_ModifyAllSameRow_DeleteTrue':
                exit('rows OLD3=stored3; log | E.OnDelete R=OLD2/stored2 X=OLD2/stored2 | E.OnDelete after R=OLD2/stored2 X=OLD2/stored2; returned ; last error  ');
            'Keep_Nested_ModifyTrueSameRow_OuterDeleteAll':
                exit('rows OLD3=stored3; log | E.OnDelete R=OLD2/stored2 X=OLD2/stored2 | E.OnDelete after R=OLD2/stored2 X=OLD2/stored2; returned ; last error  ');
            'Keep_Nested_ModifyTrueSameRow_ModifyFalse':
                exit('rows OLD2=x OLD3=stored3; log; returned ; last error  ');
            'Keep_Nested_InsertFalseDup_ModifyTrue':
                exit('rows OLD2=stored2 OLD3=stored3; log; returned ; last error DB:RecordExists The record in table NNL Row already exists. Identification fields and values: K=');
            'Keep_Nested_InsertTrueDup_OuterDeleteAll':
                exit('rows OLD2=stored2 OLD3=stored3; log | E.OnDelete R=OLD2/stored2 X=OLD2/stored2 | E.OnDelete after R=OLD2/stored2 X=OLD2/stored2; returned ; last error DB:RecordExists The record in table NNL Row already exists. Identification fields and values: K=');
            'Keep_Nested_InsertTrueDup_ModifyFalse':
                exit('rows OLD2=x OLD3=stored3; log; returned ; last error  ');
            'Sys_ExtensionTriggerFetch_InsertStatement':
                exit('rows OLD2=stored2 OLD3=stored3; log | E.OnBeforeInsert R=NEW/buf X=NEW/buf | E.OnInsert R=NEW/buf X=NEW/buf | E.OnInsert after R=OLD2/stored2 X=NEW/buf; returned ; last error DB:RecordExists There is already a record in table NNL Row that has the same values in a unique ');
            'Keep_Sys_ExtensionTriggerFetch_InsertGuarded':
                exit('rows OLD2=stored2 OLD3=stored3; log | E.OnBeforeInsert R=NEW/buf X=NEW/buf | E.OnInsert R=NEW/buf X=NEW/buf | E.OnInsert after R=OLD2/stored2 X=NEW/buf; returned false; last error  ');
            'Keep_Sys_TableTrigger_InsertStatement':
                exit('rows A=stored; returned ; last error DB:RecordExists There is already a record in table NNL Sys that has the same values in a unique ');
            'Keep_Sys_TableTrigger_InsertGuarded':
                exit('rows A=stored; returned false; last error  ');
            'Keep_Sys_Subscriber_InsertStatement':
                exit('rows A=stored; returned ; last error DB:RecordExists There is already a record in table NNL Sys that has the same values in a unique ');
            'Keep_Sys_Subscriber_InsertGuarded':
                exit('rows A=stored; returned false; last error Dialog flushed');
            'Plain_TableTrigger_ModifyTrueSameRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_ModifyTrueSameRow_ModT':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_ModifyTrueSameRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyTrueSameRow_DelT':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyTrueSameRow_DelAllT':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyFalseSameRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_ModifyFalseSameRow_ModT':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_ModifyFalseSameRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyFalseSameRow_DelT':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyFalseSameRow_DelAllT':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyAllSameRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_ModifyAllSameRow_ModT':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_ModifyAllSameRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyAllSameRow_DelT':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_ModifyAllSameRow_DelAllT':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueDup_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueDup_ModT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_TableTrigger_InsertTrueDup_DelF':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueDup_DelT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_TableTrigger_InsertTrueDup_DelAllT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_TableTrigger_InsertFalseDup_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_InsertFalseDup_ModT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_TableTrigger_InsertFalseDup_DelF':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_InsertFalseDup_DelT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_TableTrigger_InsertFalseDup_DelAllT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_TableTrigger_InsertTrueOtherRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueOtherRow_ModT':
                exit('rows OTHER=dup P1=caller P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueOtherRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueOtherRow_DelT':
                exit('rows OTHER=dup P2=second; last error  ');
            'Plain_TableTrigger_InsertTrueOtherRow_DelAllT':
                exit('rows OTHER=dup P2=second; last error  ');
            'Plain_Subscriber_ModifyTrueSameRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_Subscriber_ModifyTrueSameRow_ModT':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_Subscriber_ModifyTrueSameRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyTrueSameRow_DelT':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyTrueSameRow_DelAllT':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyFalseSameRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_Subscriber_ModifyFalseSameRow_ModT':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_Subscriber_ModifyFalseSameRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyFalseSameRow_DelT':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyFalseSameRow_DelAllT':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyAllSameRow_ModF':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_Subscriber_ModifyAllSameRow_ModT':
                exit('rows P1=caller P2=second; last error  ');
            'Plain_Subscriber_ModifyAllSameRow_DelF':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyAllSameRow_DelT':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_ModifyAllSameRow_DelAllT':
                exit('rows P2=second; last error  ');
            'Plain_Subscriber_InsertTrueDup_ModF':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertTrueDup_ModT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertTrueDup_DelF':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertTrueDup_DelT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertTrueDup_DelAllT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertFalseDup_ModF':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertFalseDup_ModT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertFalseDup_DelF':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertFalseDup_DelT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertFalseDup_DelAllT':
                exit('rows P1=stored P2=second; last error DB:RecordExists The record in table NNL Plain already exists. Identification fields and values: ');
            'Plain_Subscriber_InsertTrueOtherRow_ModF':
                exit('rows OTHER=dup P1=caller P2=second; last error  ');
            'Plain_Subscriber_InsertTrueOtherRow_ModT':
                exit('rows OTHER=dup P1=caller P2=second; last error  ');
            'Plain_Subscriber_InsertTrueOtherRow_DelF':
                exit('rows OTHER=dup P2=second; last error  ');
            'Plain_Subscriber_InsertTrueOtherRow_DelT':
                exit('rows OTHER=dup P2=second; last error  ');
            'Plain_Subscriber_InsertTrueOtherRow_DelAllT':
                exit('rows OTHER=dup P2=second; last error  ');
        end;
        exit('');
    end;
}
