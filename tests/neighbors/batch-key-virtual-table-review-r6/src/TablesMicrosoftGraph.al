// Tables of the matrix "every key form in a table of each TableType" (BC cells: corpus PR 2781, "LT Key Type Matrix").

table 50107 "KM Live MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) {  }
        key(Plain; A) {  }
        key(Sum; B) { SumIndexFields = Amt; }
        key(SumNoSift; Amt) { SumIndexFields = Amt; MaintainSIFTIndex = false; }
        key(SumSift; A, B) { SumIndexFields = Amt; MaintainSIFTIndex = true; }
        key(SumNoSql; B, A) { SumIndexFields = Amt; MaintainSQLIndex = false; }
        key(Sql; A, Amt) { SQLIndex = Amt, A; }
        key(SqlNoSql; Amt, A) { SQLIndex = Amt; MaintainSQLIndex = false; }
        key(SqlSum; B, Amt) { SQLIndex = B; SumIndexFields = Amt; MaintainSQLIndex = true; }
        key(Uniq; A, PK) { Unique = true; }
        key(Incl; B, PK) { IncludedFields = Amt; }
        key(UniqSum; Amt, PK) { Unique = true; SumIndexFields = Amt; }
        key(NoClust; A, B, PK) { Clustered = false; }
        key(EnTrue; B, A, PK) { Enabled = true; }
        key(Dis; A, B, Amt) { Enabled = false; }
        key(DisSum; B, A, Amt) { Enabled = false; SumIndexFields = Amt; }
        key(DisSumSift; Amt, A, B) { Enabled = false; SumIndexFields = Amt; MaintainSIFTIndex = true; }
        key(DisSumNoSift; Amt, B, A) { Enabled = false; SumIndexFields = Amt; MaintainSIFTIndex = false; }
        key(DisSql; A, Amt, B) { Enabled = false; SQLIndex = B, A; }
        key(DisSqlNoSql; B, Amt, A) { Enabled = false; SQLIndex = B; MaintainSQLIndex = false; }
        key(DisSqlSum; Amt, B) { Enabled = false; SQLIndex = B; SumIndexFields = Amt; MaintainSQLIndex = true; }
        key(DisUniq; Amt, B, PK) { Enabled = false; Unique = true; }
        key(DisIncl; Amt, A, PK) { Enabled = false; IncludedFields = B; }
        key(Pend; A, Amt, PK) { ObsoleteState = Pending; ObsoleteReason = 'soon'; }
        key(PendSum; B, Amt, PK) { ObsoleteState = Pending; ObsoleteReason = 'soon'; SumIndexFields = Amt; SQLIndex = B; }
        key(PendDisSum; A, B, Amt, PK) { ObsoleteState = Pending; ObsoleteReason = 'soon'; Enabled = false; SumIndexFields = Amt; }
        key(Names; "B,C", "Say ""Hi""") { SumIndexFields = "say ""hi""", AMT; SQLIndex = "b,c", "SAY ""HI"""; }
    }
}

table 50115 "KM Gone MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) {  }
        key(GPlain; A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(Two; B) { SumIndexFields = Amt; }
        key(GSum; Amt) { ObsoleteState = Removed; ObsoleteReason = 'gone'; SumIndexFields = Amt; }
        key(GSumNoSift; A, B) { ObsoleteState = Removed; ObsoleteReason = 'gone'; SumIndexFields = Amt; MaintainSIFTIndex = false; }
        key(GSql; B, A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; SQLIndex = A, B; }
        key(GSqlNoSql; A, Amt) { ObsoleteState = Removed; ObsoleteReason = 'gone'; SQLIndex = A; MaintainSQLIndex = false; }
        key(GDis; Amt, A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Enabled = false; }
        key(GDisSum; B, Amt) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Enabled = false; SumIndexFields = Amt; }
        key(GDisSql; Amt, B) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Enabled = false; SQLIndex = B; }
        key(GUniq; A, PK) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Unique = true; }
        key(GIncl; B, PK) { ObsoleteState = Removed; ObsoleteReason = 'gone'; IncludedFields = Amt; }
        key(GNames; "B,C", PK) { ObsoleteState = Removed; ObsoleteReason = 'gone'; SumIndexFields = "SAY ""hi"""; SQLIndex = "b,C"; }
        key(Dis; Amt, PK) { Enabled = false; }
        key(Last; A, B, PK) {  }
    }
}

table 50123 "KM PkTrue MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
        key(K2; A) {  }
    }
}

table 50131 "KM PkFalse MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) { Clustered = false; }
        key(K2; A) {  }
    }
}

table 50139 "KM TwoClust MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) { Clustered = false; }
        key(K2; A) { Clustered = true; SQLIndex = A; }
    }
}

table 50147 "KM DisClust MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) {  }
        key(K2; A) { Enabled = false; Clustered = true; SumIndexFields = Amt; }
    }
}

table 50155 "KM GoneClust MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) {  }
        key(K2; A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; Clustered = true; }
        key(K3; B) {  }
    }
}

table 50163 "KM PendClust MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) {  }
        key(K2; A) { ObsoleteState = Pending; ObsoleteReason = 'soon'; Clustered = true; }
    }
}

table 50171 "KM PkProps MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK, A) { SumIndexFields = Amt; SQLIndex = A, PK; }
        key(K2; B) {  }
    }
}

table 50179 "KM PkNoSift MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) { SumIndexFields = Amt; MaintainSIFTIndex = false; MaintainSQLIndex = true; Enabled = true; }
    }
}

table 50185 "KM UniqIncl MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }

    keys
    {
        key(PK; PK) {  }
        key(K2; A) { Unique = true; IncludedFields = B; }
    }
}

table 50193 "KM NoKeys MicrosoftGraph"
{
    TableType = MicrosoftGraph;
    fields
    {
        field(1; PK; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Amt; Decimal) { }
        field(5; "B,C"; Integer) { }
        field(6; "Say ""Hi"""; Decimal) { }
    }
}
