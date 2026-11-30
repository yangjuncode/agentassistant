<template>
  <div v-if="expiresAt" class="timeout-countdown row items-center no-wrap">
    <q-icon name="timer" size="14px" class="q-mr-xs" />
    <span>{{ remainingText }} 后自动取消</span>
    <q-btn flat dense round icon="refresh" size="xs" class="q-ml-xs" @click.stop="$emit('extend')">
      <q-tooltip>保持活动：倒计时重置为{{ extensionText }}</q-tooltip>
    </q-btn>
  </div>
</template>

<script setup lang="ts">
import { computed, onBeforeUnmount, ref } from 'vue';

const props = defineProps<{
  expiresAt?: Date | undefined;
  extensionSeconds: number;
}>();

defineEmits<{
  (e: 'extend'): void;
}>();

const now = ref(Date.now());
const ticker = window.setInterval(() => {
  now.value = Date.now();
}, 1000);

onBeforeUnmount(() => {
  window.clearInterval(ticker);
});

const remainingText = computed(() => {
  if (!props.expiresAt) return '';
  const totalSeconds = Math.max(0, Math.floor((props.expiresAt.getTime() - now.value) / 1000));
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;
  const mm = String(minutes).padStart(2, '0');
  const ss = String(seconds).padStart(2, '0');
  return hours > 0 ? `${hours}:${mm}:${ss}` : `${mm}:${ss}`;
});

const extensionText = computed(() => {
  if (props.extensionSeconds < 60) return `${props.extensionSeconds}秒`;
  const minutes = props.extensionSeconds / 60;
  return `${Number.isInteger(minutes) ? minutes : minutes.toFixed(1)}分钟`;
});
</script>

<style scoped>
.timeout-countdown {
  display: inline-flex;
  padding: 2px 4px 2px 7px;
  margin-left: 6px;
  border: 1px solid rgba(25, 118, 210, 0.28);
  border-radius: 12px;
  color: #1976d2;
  background: rgba(25, 118, 210, 0.08);
  font-weight: 600;
  line-height: 1;
}
</style>
