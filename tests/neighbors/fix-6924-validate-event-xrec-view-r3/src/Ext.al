tableextension 89407 "XS Row Ext" extends "XS Row"
{
    fields
    {
        modify(E1)
        {
            trigger OnBeforeValidate()
            var
                Other: Record "XS Row";
            begin
                L.Put('EB');
                case L.Ext() of
                    'EBrec':
                        Validate(E2, 'inner');
                    'EBvar':
                        begin
                            Other := Rec;
                            Other.Validate(E2, 'inner');
                        end;
                end;
                ReadX('EBn');
            end;

            trigger OnAfterValidate()
            var
                Other: Record "XS Row";
            begin
                L.Put('EA');
                case L.Ext() of
                    'EArec':
                        Validate(E2, 'inner');
                    'EAvar':
                        begin
                            Other := Rec;
                            Other.Validate(E2, 'inner');
                        end;
                end;
                ReadX('EAn');
            end;
        }
    }
    var
        L: Codeunit "XS Log";
}
