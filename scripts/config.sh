# Your settings. services.sh and enter.sh read this file.
TIMEZONE="Etc/UTC"                      # for example Asia/Kolkata
DNS="1.1.1.1 8.8.8.8"                   # or your router's address
MODEL="Qwen3.5-2B-Q4_0.gguf"            # file name inside /data/linux/models
THREADS=2                               # writing the answer (2 was best on the Pixel 5)
THREADS_BATCH=8                         # reading the question
CONTEXT=8192                            # lower this if the phone runs out of memory
CHARGE_STOP=60                          # percent; only works on phones with Google's charge limit files
CHARGE_START=50
