<template>
  <div class="flex flex-col h-full">
    <div class="flex items-center justify-between p-4 border-b border-slate-75 dark:border-slate-700">
      <div>
        <h1 class="text-xl font-medium text-slate-800 dark:text-slate-100">
          {{ $t('CRM.OPPORTUNITIES.TITLE') }}
        </h1>
        <p class="text-sm text-slate-600 dark:text-slate-300 mt-1">
          {{ $t('CRM.OPPORTUNITIES.DESCRIPTION') }}
        </p>
      </div>
      <woot-button
        color-scheme="primary"
        icon="add"
        @click="openNewOpportunityModal"
      >
        {{ $t('CRM.OPPORTUNITIES.NEW_OPPORTUNITY') }}
      </woot-button>
    </div>
    
    <div class="flex-1 p-4">
      <div class="text-center py-8">
        <fluent-icon icon="target" size="48" class="text-slate-400 mb-4" />
        <h3 class="text-lg font-medium text-slate-800 dark:text-slate-100 mb-2">
          CRM Opportunities
        </h3>
        <p class="text-slate-600 dark:text-slate-300">
          Manage your sales opportunities here. This feature is coming soon!
        </p>
      </div>
    </div>
  </div>
</template>

<script>
export default {
  name: 'CrmOpportunities',
  methods: {
    openNewOpportunityModal() {
      // TODO: Implement new opportunity modal
      console.log('Opening new opportunity modal...');
    },
  },
};
</script>
