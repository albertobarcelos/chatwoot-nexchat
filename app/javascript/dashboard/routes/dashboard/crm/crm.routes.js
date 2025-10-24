import { frontendURL } from '../../../helper/URLHelper';

const CrmPipelines = () => import('../../../routes/dashboard/crm/CrmPipelines.vue');
const CrmOpportunities = () => import('../../../routes/dashboard/crm/CrmOpportunities.vue');

export const routes = [
  {
    path: frontendURL('accounts/:accountId/crm/pipelines'),
    name: 'crm_pipelines',
    meta: {
      permissions: ['administrator', 'agent'],
    },
    component: CrmPipelines,
  },
  {
    path: frontendURL('accounts/:accountId/crm/opportunities'),
    name: 'crm_opportunities',
    meta: {
      permissions: ['administrator', 'agent'],
    },
    component: CrmOpportunities,
  },
];

export default { routes };
