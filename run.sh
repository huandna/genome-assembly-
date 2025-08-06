#Repeat masking:
~/RepeatMasker-4.0.5/RepeatMasker -nolow -no_is -norna -parallel 1 -lib repeat.fasta genome.fasta

#Protein-coding genes annotations:
#Transcriptome-based annotation:
~/trinityrnaseq-2.0.6/Trinity --seqType fq --left RNA_1.fq.gz --right RNA_2.fq.gz --CPU 6 --max_memory 20G
perl ~/PASApipeline.v2.4.1/Launch_PASA_pipeline.pl -c alignAssembly.config -C -R -g genome.masked.fasta -t trinity.fasta --ALIGNERS gmap --CPU 12
~/PASApipeline.v2.4.1/scripts/pasa_asmbls_to_training_set.dbi --pasa_transcripts_fasta lib_mydb.sqlite.assemblies.fasta --pasa_transcripts_gff3 lib_mydb.sqlite.pasa_assemblies.gff3

#Homology-based prediction:
java -jar ~/GeMoMa/GeMoMa-1.9.jar CLI GeMoMaPipeline threads=4 outdir=output GeMoMa.Score=ReAlign AnnotationFinalizer.r=NO o=true t=genome.masked.fasta a=homology_specise.gff g= homology_specise.genome.fasta

#De novo gene prediction:
Augustus:
~/augustus-3.2.3/bin/augustus --species=zebrafish --AUGUSTUS_CONFIG_PATH=~/augustus-3.2.3/config --uniqueGeneId=true --noInFrameStop=true --gff3=on --strand=both genome.masked.fasta > genome.masked.augustus

#Glimmer
extract -t training_genes.fasta genome.masked.fasta > training.seq 
build-icm -r training.icm training.seq
glimmer3 genome.masked.fasta model.icm output_prefix

#EVM pipline:
cat denovo.gff proteinprediction.gff transcript.gff >all.gff

~/EVidenceModeler-master/EvmUtils/partition_EVM_inputs.pl --genome genome.masked.fasta \
     --gene_predictions all.gff \
     --segmentSize 500000 --overlapSize 10000 --partition_listing partitions_list.out

~/EVidenceModeler-master/EvmUtils/write_EVM_commands.pl \
    --partitions ~/01.partitions/partitions_list.out \
    --genome genome.masked.fasta \
    --gene_predictions all.gff \
    --weights weights.txt \
--output_file_name evm.out > commands.list

sh commands.list

~/EVidenceModeler-master/EvmUtils/recombine_EVM_partial_outputs.pl --partitions partitions_list.out --output_file_name evm.out
~/EVidenceModeler-master/EvmUtils/convert_EVM_outputs_to_GFF3.pl --partitions 
partitions_list.out --output_file_name evm.out --genome genome.masked.fasta
find 01.partitions -regex ".*evm.out.gff3" -exec cat {} \; > EVM.all.gff3

#Circos:
~/circos-0.69-3/bin/circos -conf etc/circos.conf -debug_group summary,timer > run.out
