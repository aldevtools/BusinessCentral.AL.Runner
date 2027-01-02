table 54920 "NB92 Row"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; Q; Integer)
        {
            trigger OnValidate()
            begin
                Trace += 'T';
            end;
        }
        field(3; QQ; Integer)
        {
            trigger OnValidate()
            begin
                Trace += 'T';
            end;
        }
        field(4; M; Integer)
        {
            trigger OnValidate()
            begin
                Trace += 'T';
            end;
        }
        field(5; "𝔸"; Integer)
        {
            trigger OnValidate()
            begin
                Trace += 'T';
            end;
        }
        field(10; Trace; Text[100]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}
