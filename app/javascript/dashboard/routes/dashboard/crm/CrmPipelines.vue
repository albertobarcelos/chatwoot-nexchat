<template>
  <div class="flex flex-col h-full">
    <div class="flex items-center justify-between p-4 border-b border-slate-75 dark:border-slate-700">
      <div>
        <h1 class="text-xl font-medium text-slate-800 dark:text-slate-100">
          {{ $t('CRM.PIPELINES.TITLE') }}
        </h1>
        <p class="text-sm text-slate-600 dark:text-slate-300 mt-1">
          {{ $t('CRM.PIPELINES.DESCRIPTION') }}
        </p>
      </div>
      <woot-button
        color-scheme="primary"
        icon="add"
        @click="openNewPipelineModal"
      >
        {{ $t('CRM.PIPELINES.NEW_PIPELINE') }}
      </woot-button>
    </div>
    
    <div class="flex-1 p-4">
      <div class="text-center py-8">
        <fluent-icon icon="pipeline" size="48" class="text-slate-400 mb-4" />
        <h3 class="text-lg font-medium text-slate-800 dark:text-slate-100 mb-2">
          CRM Pipelines
        </h3>
        <p class="text-slate-600 dark:text-slate-300">
          Manage your sales pipelines here. This feature is coming soon!
        </p>
      </div>
    </div>
  </div>
</template>

<script>
export default {
  name: 'CrmPipelines',
  methods: {
    openNewPipelineModal() {
      // TODO: Implement new pipeline modal
      console.log('Opening new pipeline modal...');
    },
  },
};
</script>
