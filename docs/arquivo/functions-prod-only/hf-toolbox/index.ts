import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M08 CLI Agents + M18 TRL Config + M26 Transformers.js + M28 Argilla
// M29 Trackio + M30 Optimum + M34 Kernel Hub v2-hardened
// verify_jwt=true
const TOOLBOX = {
  cli_agents: {
    smolagent: {
      install: 'pip install smolagents[toolkit]',
      run: 'smolagent "Your task here" --model Qwen/Qwen3-30B-A3B',
      web: 'webagent "Navigate to example.com and extract data" --model anthropic/claude-sonnet',
      custom: 'smolagent --tools web_search,calculator --model {model} "{task}"'
    },
    autotrain: {
      install: 'pip install autotrain-advanced',
      sft: 'autotrain llm --train --model {model} --data-path {data} --trainer sft --peft --quantization int4',
      orpo: 'autotrain llm --train --model {model} --data-path {data} --trainer orpo --peft --quantization int4'
    }
  },
  trl_configs: {
    sft: {
      library: 'trl>=1.0',
      trainer: 'SFTTrainer',
      key_params: {
        max_seq_length: 2048,
        packing: true,
        dataset_text_field: 'text'
      }
    },
    dpo: {
      library: 'trl>=1.0',
      trainer: 'DPOTrainer',
      key_params: {
        beta: 0.1,
        max_length: 1024,
        max_prompt_length: 512
      }
    },
    orpo: {
      library: 'trl>=1.0',
      trainer: 'ORPOTrainer',
      key_params: {
        beta: 0.1,
        max_length: 1024,
        max_prompt_length: 512
      }
    },
    kto: {
      library: 'trl>=1.0',
      trainer: 'KTOTrainer',
      key_params: {
        beta: 0.1,
        desirable_weight: 1.0,
        undesirable_weight: 1.0
      }
    },
    ppo: {
      library: 'trl>=1.0',
      trainer: 'PPOTrainer',
      key_params: {
        learning_rate: 1.41e-5,
        batch_size: 256,
        mini_batch_size: 1
      }
    },
    code_snippet: `from trl import {trainer}\nfrom transformers import AutoModelForCausalLM, AutoTokenizer\nfrom peft import LoraConfig\n\nmodel = AutoModelForCausalLM.from_pretrained("{model}", load_in_4bit=True)\ntokenizer = AutoTokenizer.from_pretrained("{model}")\npeft_config = LoraConfig(r=16, lora_alpha=32, target_modules="all-linear")\n\ntrainer = {trainer}(model=model, tokenizer=tokenizer, train_dataset=dataset, peft_config=peft_config, args=training_args)\ntrainer.train()`
  },
  transformers_js: {
    install: 'npm install @huggingface/transformers',
    models: {
      embedding: {
        model: 'Xenova/all-MiniLM-L6-v2',
        task: 'feature-extraction',
        use_case: 'Client-side semantic search'
      },
      classification: {
        model: 'Xenova/distilbert-base-uncased-finetuned-sst-2-english',
        task: 'text-classification',
        use_case: 'Sentiment in browser'
      },
      ner: {
        model: 'Xenova/bert-base-NER',
        task: 'token-classification',
        use_case: 'Entity extraction in browser'
      },
      qa: {
        model: 'Xenova/distilbert-base-cased-distilled-squad',
        task: 'question-answering',
        use_case: 'QA in browser'
      },
      summarize: {
        model: 'Xenova/distilbart-cnn-6-6',
        task: 'summarization',
        use_case: 'Summarize in browser'
      },
      translate: {
        model: 'Xenova/nllb-200-distilled-600M',
        task: 'translation',
        use_case: 'Translate PT-EN in browser'
      }
    },
    code_snippet: `import { pipeline } from '@huggingface/transformers';\nconst classifier = await pipeline('text-classification', 'Xenova/distilbert-base-uncased-finetuned-sst-2-english');\nconst result = await classifier('This product is amazing!');\nconsole.log(result); // [{label: 'POSITIVE', score: 0.99}]`
  },
  argilla: {
    install: 'pip install argilla',
    setup: 'argilla server start',
    create_dataset: `import argilla as rg\nrg.init(api_url="http://localhost:6900", api_key="admin.apikey")\ndataset = rg.FeedbackDataset(...)\ndataset.push_to_argilla(name="promo-brindes-training")`,
    integration: 'Export from Argilla -> JSONL -> AutoTrain -> Fine-tune'
  },
  trackio: {
    install: 'pip install trackio',
    usage: `import trackio\ntrackio.init(project="promo-brindes")\ntrackio.log({"loss": 0.5, "accuracy": 0.85, "epoch": 1})`,
    integration: 'Compatible with AutoTrain --log tensorboard'
  },
  optimum: {
    install: 'pip install optimum[onnxruntime]',
    export_onnx: 'optimum-cli export onnx --model {model} --task text-generation {output_dir}',
    quantize: 'optimum-cli quantize --model {model} --quantization int8 {output_dir}',
    benchmark: 'optimum-cli benchmark --model {model} --task text-generation --framework onnxruntime',
    speedup: '2-5x faster inference vs vanilla PyTorch'
  },
  kernel_hub: {
    description: 'HuggingFace Kernel Hub - optimized GPU kernels for inference',
    url: 'https://huggingface.co/docs/transformers/main/en/perf_train_gpu_one#using-kernels',
    auto_usage: 'Transformers v5+ automatically loads optimized kernels for your GPU',
    supported_gpus: [
      'NVIDIA A100',
      'NVIDIA H100',
      'NVIDIA L40S',
      'AMD MI250',
      'AMD MI300X'
    ],
    example: `from transformers import AutoModelForCausalLM\n# Kernels are loaded automatically in transformers v5+\nmodel = AutoModelForCausalLM.from_pretrained("{model}", attn_implementation="flash_attention_2")`
  }
};
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  if (req.method === 'GET') {
    return new Response(JSON.stringify({
      tools: Object.keys(TOOLBOX),
      description: 'HuggingFace Toolbox - configs, CLI commands, and integration guides',
      improvements: [
        'M08 CLI Agents',
        'M18 TRL',
        'M26 Transformers.js',
        'M28 Argilla',
        'M29 Trackio',
        'M30 Optimum',
        'M34 Kernel Hub'
      ],
      version: 'v2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
  try {
    const { tool, model, task, data, output_dir } = await req.json();
    if (!tool) return new Response(JSON.stringify({
      error: 'tool required',
      available: Object.keys(TOOLBOX)
    }), {
      status: 400
    });
    let config = TOOLBOX[tool];
    if (!config) return new Response(JSON.stringify({
      error: `Unknown tool: ${tool}`,
      available: Object.keys(TOOLBOX)
    }), {
      status: 400
    });
    const configStr = JSON.stringify(config).replace(/\{model\}/g, model || 'meta-llama/Llama-3.1-8B-Instruct').replace(/\{task\}/g, task || 'Respond to customer queries').replace(/\{data\}/g, data || './training_data').replace(/\{output_dir\}/g, output_dir || './optimized_model').replace(/\{trainer\}/g, config?.trainer || 'SFTTrainer');
    return new Response(JSON.stringify({
      tool,
      config: JSON.parse(configStr),
      version: 'v2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  } catch (e) {
    return new Response(JSON.stringify({
      error: e instanceof Error ? e.message : 'Error'
    }), {
      status: 500
    });
  }
});
