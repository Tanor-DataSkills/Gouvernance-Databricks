CREATE OR REPLACE FUNCTION prod_governance.abac.filter_site_usine(code_usine STRING)
RETURNS BOOLEAN
RETURN (
    -- Accès global pour la direction, les stewards, les admins et les pipelines ETL
    is_account_group_member('GRP_DBX_DIRECTION_INDUS')
    OR is_account_group_member('GRP_DBX_STEWARDS_PROD')
    OR is_account_group_member('GRP_DBX_ADMIN_UC')
    OR is_account_group_member('GRP_DBX_SP_PIPELINES')
    -- Cloisonnement strict par usine
    OR (is_account_group_member('GRP_DBX_USINE_BRON')         AND UPPER(code_usine) = 'BRON')
    OR (is_account_group_member('GRP_DBX_USINE_DOUAI')        AND UPPER(code_usine) = 'DOUAI')
    OR (is_account_group_member('GRP_DBX_USINE_VALENCIENNES') AND UPPER(code_usine) = 'VALENCIENNES')
);
